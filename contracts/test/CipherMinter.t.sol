// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test, console} from "forge-std/Test.sol";
import {CipherMinter} from "../src/CipherMinter.sol";

// ============================================================
//  Minimal mock for IEncryptedERC721 — records calls only
// ============================================================
contract MockNFT {
    uint256 public tokenIds;
    uint256 public maxNumber;
    uint256 public price;
    uint256 public mintFromCallCount;
    address public lastMintFromTo;
    bool public shouldRevert;

    constructor(uint256 _maxNumber, uint256 _price) {
        maxNumber = _maxNumber;
        price = _price;
    }

    function mintFrom(
        uint[2] calldata,
        uint[2][2] calldata,
        uint[2] calldata,
        uint[14] calldata,
        address to
    ) external {
        if (shouldRevert) revert("MockNFT: forced revert");
        mintFromCallCount++;
        tokenIds++;
        lastMintFromTo = to;
    }

    function setMaxNumber(uint256 n) external {
        maxNumber = n;
    }

    function setTokenIds(uint256 n) external {
        tokenIds = n;
    }

    function setPrice(uint256 n) external {
        price = n;
    }

    function setShouldRevert(bool b) external {
        shouldRevert = b;
    }
}

// ============================================================
//  CipherMinter tests — fully isolated from EncryptedERC721
// ============================================================
contract CipherMinterTest is Test {
    event SignerUpdated(address indexed oldSigner, address indexed newSigner);
    event ArtistUpdated(address indexed oldArtist, address indexed newArtist);

    CipherMinter public minter;
    MockNFT public nft;

    address public artist;
    address public alice;
    address public bob;

    uint256 public signerKey;
    address public signerAddr;

    // Zero proof data — MockNFT ignores it
    uint[2] internal pA;
    uint[2][2] internal pB;
    uint[2] internal pC;
    uint[14] internal pubSignals;

    // Required to receive ETH in withdraw() tests
    receive() external payable {}

    function setUp() public {
        artist = makeAddr("artist");
        alice = makeAddr("alice");
        bob = makeAddr("bob");

        (signerAddr, signerKey) = makeAddrAndKey("signer");

        nft = new MockNFT(150, 0.1 ether);
        minter = new CipherMinter(address(nft), artist, signerAddr);

        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    // ─────────────────────────────────────────────────────────────
    //  Signature helpers
    // ─────────────────────────────────────────────────────────────

    function _domainSeparator() internal view returns (bytes32) {
        (
            ,
            string memory name,
            string memory version,
            uint256 chainId,
            address verifyingContract,
            ,

        ) = minter.eip712Domain();
        return
            keccak256(
                abi.encode(
                    keccak256(
                        "EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"
                    ),
                    keccak256(bytes(name)),
                    keccak256(bytes(version)),
                    chainId,
                    verifyingContract
                )
            );
    }

    function _sign(
        uint256 key,
        address wallet
    ) internal view returns (bytes memory) {
        bytes32 structHash = keccak256(
            abi.encode(minter.ALLOWLIST_TYPEHASH(), wallet)
        );
        bytes32 digest = keccak256(
            abi.encodePacked("\x19\x01", _domainSeparator(), structHash)
        );
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(key, digest);
        return abi.encodePacked(r, s, v);
    }

    function _sign(address wallet) internal view returns (bytes memory) {
        return _sign(signerKey, wallet);
    }

    // ─────────────────────────────────────────────────────────────
    //  Constructor
    // ─────────────────────────────────────────────────────────────

    function test_constructor_setsState() public view {
        assertEq(address(minter.nft()), address(nft));
        assertEq(minter.artist(), artist);
        assertEq(minter.signer(), signerAddr);
        assertEq(minter.owner(), address(this));
    }

    function test_constructor_revertsZeroNft() public {
        vm.expectRevert("Invalid nft");
        new CipherMinter(address(0), artist, signerAddr);
    }

    function test_constructor_revertsZeroArtist() public {
        vm.expectRevert("Invalid artist");
        new CipherMinter(address(nft), address(0), signerAddr);
    }

    function test_constructor_revertsZeroSigner() public {
        vm.expectRevert("Invalid signer");
        new CipherMinter(address(nft), artist, address(0));
    }

    // ─────────────────────────────────────────────────────────────
    //  Typehash — a typo here silently breaks all signatures
    // ─────────────────────────────────────────────────────────────

    function test_allowlistTypehash_correct() public view {
        assertEq(
            minter.ALLOWLIST_TYPEHASH(),
            keccak256("Allowlist(address wallet)")
        );
    }

    // ─────────────────────────────────────────────────────────────
    //  mint
    // ─────────────────────────────────────────────────────────────

    function test_mint_happyPath() public {
        uint256 artistBefore = artist.balance;

        vm.prank(alice);
        minter.mint{value: 0.1 ether}(pA, pB, pC, pubSignals, alice);

        assertEq(nft.mintFromCallCount(), 1);
        assertEq(artist.balance - artistBefore, 0.1 ether);
    }

    function test_mint_forwardsRecipientToNft() public {
        vm.prank(alice);
        minter.mint{value: 0.1 ether}(pA, pB, pC, pubSignals, bob); // gift to bob

        assertEq(nft.lastMintFromTo(), bob);
    }

    function test_mint_revertsWrongPrice() public {
        vm.prank(alice);
        vm.expectRevert("Wrong price");
        minter.mint{value: 0.05 ether}(pA, pB, pC, pubSignals, alice);
    }

    function test_mint_priceReadFromNft() public {
        nft.setPrice(0.2 ether);

        vm.prank(alice);
        vm.expectRevert("Wrong price");
        minter.mint{value: 0.1 ether}(pA, pB, pC, pubSignals, alice); // old price rejected

        vm.prank(alice);
        minter.mint{value: 0.2 ether}(pA, pB, pC, pubSignals, alice); // new price accepted
        assertEq(nft.mintFromCallCount(), 1);
    }

    // ─────────────────────────────────────────────────────────────
    //  mintAllowlist
    // ─────────────────────────────────────────────────────────────

    function test_mintAllowlist_happyPath() public {
        bytes memory sig = _sign(alice);
        uint256 artistBefore = artist.balance;

        vm.prank(alice);
        minter.mintAllowlist{value: 0.08 ether}(
            pA,
            pB,
            pC,
            pubSignals,
            alice,
            sig
        );

        assertEq(nft.mintFromCallCount(), 1);
        assertEq(artist.balance - artistBefore, 0.08 ether);
        assertTrue(minter.allowlistUsed(alice));
    }

    function test_mintAllowlist_revertsWrongPrice() public {
        bytes memory sig = _sign(alice);

        vm.prank(alice);
        vm.expectRevert("Wrong allowlist price");
        minter.mintAllowlist{value: 0.05 ether}(
            pA,
            pB,
            pC,
            pubSignals,
            alice,
            sig
        );
    }

    function test_mintAllowlist_revertsDoubleUse() public {
        bytes memory sig = _sign(alice);

        vm.startPrank(alice);
        minter.mintAllowlist{value: 0.08 ether}(
            pA,
            pB,
            pC,
            pubSignals,
            alice,
            sig
        );

        vm.expectRevert("Allowlist spot already used");
        minter.mintAllowlist{value: 0.08 ether}(
            pA,
            pB,
            pC,
            pubSignals,
            alice,
            sig
        );
        vm.stopPrank();
    }

    function test_mintAllowlist_revertsWrongSigner() public {
        (, uint256 randomKey) = makeAddrAndKey("random");
        bytes memory badSig = _sign(randomKey, alice);

        vm.prank(alice);
        vm.expectRevert("Invalid allowlist signature");
        minter.mintAllowlist{value: 0.08 ether}(
            pA,
            pB,
            pC,
            pubSignals,
            alice,
            badSig
        );
    }

    function test_mintAllowlist_revertsReplayByDifferentCaller() public {
        // Signer approved Alice. Bob cannot use Alice's signature because the
        // contract rebuilds the digest from msg.sender (Bob), not from the `to` param.
        bytes memory aliceSig = _sign(alice);

        vm.prank(bob);
        vm.expectRevert("Invalid allowlist signature");
        minter.mintAllowlist{value: 0.08 ether}(
            pA,
            pB,
            pC,
            pubSignals,
            bob,
            aliceSig
        );
    }

    // ─────────────────────────────────────────────────────────────
    //  setSigner
    // ─────────────────────────────────────────────────────────────

    function test_setSigner_updatesAndEmits() public {
        address newSigner = makeAddr("newSigner");

        vm.expectEmit(true, true, false, false);
        emit SignerUpdated(signerAddr, newSigner);

        minter.setSigner(newSigner);
        assertEq(minter.signer(), newSigner);
    }

    function test_setSigner_revertsNonOwner() public {
        vm.prank(alice);
        vm.expectRevert("UNAUTHORIZED");
        minter.setSigner(makeAddr("newSigner"));
    }

    function test_setSigner_revertsZeroAddress() public {
        vm.expectRevert("Invalid signer");
        minter.setSigner(address(0));
    }

    function test_setSigner_rotationInvalidatesOldSig() public {
        (address newSignerAddr, uint256 newSignerKey) = makeAddrAndKey(
            "newSigner"
        );

        // Compute sigs BEFORE pranking — _sign calls minter.eip712Domain() internally
        // and would consume vm.expectRevert if inlined as a call argument
        bytes memory oldSig = _sign(signerKey, alice);
        bytes memory newSig = _sign(newSignerKey, alice);

        minter.setSigner(newSignerAddr);

        // Old sig rejected
        vm.prank(alice);
        vm.expectRevert("Invalid allowlist signature");
        minter.mintAllowlist{value: 0.08 ether}(
            pA,
            pB,
            pC,
            pubSignals,
            alice,
            oldSig
        );

        // New sig accepted
        vm.prank(alice);
        minter.mintAllowlist{value: 0.08 ether}(
            pA,
            pB,
            pC,
            pubSignals,
            alice,
            newSig
        );
        assertEq(nft.mintFromCallCount(), 1);
    }

    // ─────────────────────────────────────────────────────────────
    //  setArtist
    // ─────────────────────────────────────────────────────────────

    function test_setArtist_updatesAndEmits() public {
        address newArtist = makeAddr("newArtist");

        vm.expectEmit(true, true, false, false);
        emit ArtistUpdated(artist, newArtist);

        minter.setArtist(newArtist);
        assertEq(minter.artist(), newArtist);
    }

    function test_setArtist_revertsNonOwner() public {
        vm.prank(alice);
        vm.expectRevert("UNAUTHORIZED");
        minter.setArtist(makeAddr("newArtist"));
    }

    function test_setArtist_revertsZeroAddress() public {
        vm.expectRevert("Invalid artist");
        minter.setArtist(address(0));
    }

    function test_setArtist_newArtistReceivesPayment() public {
        address newArtist = makeAddr("newArtist");
        minter.setArtist(newArtist);

        vm.prank(alice);
        minter.mint{value: 0.1 ether}(pA, pB, pC, pubSignals, alice);

        assertEq(newArtist.balance, 0.1 ether);
    }

    // ─────────────────────────────────────────────────────────────
    //  withdraw
    // ─────────────────────────────────────────────────────────────

    function test_withdraw_sendsBalanceToOwner() public {
        vm.deal(address(minter), 0.5 ether);
        uint256 ownerBefore = address(this).balance;

        minter.withdraw();

        assertEq(address(this).balance - ownerBefore, 0.5 ether);
        assertEq(address(minter).balance, 0);
    }

    function test_withdraw_revertsNonOwner() public {
        vm.prank(alice);
        vm.expectRevert("UNAUTHORIZED");
        minter.withdraw();
    }

    // ─────────────────────────────────────────────────────────────
    //  remainingSupply
    // ─────────────────────────────────────────────────────────────

    function test_remainingSupply() public {
        nft.setMaxNumber(50);
        nft.setTokenIds(30);
        assertEq(minter.remainingSupply(), 20);
    }
}
