// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import {NFTMarketplace} from "../src/Nightmarket.sol";

// Mock EncryptedERC721 for testing
contract MockEncryptedERC721 {
    function verifiedTransferFrom(
        address,
        address,
        uint256,
        uint[2] calldata,
        uint[2][2] calldata,
        uint[2] calldata,
        uint[13] calldata
    ) external pure {
        // Mock implementation - does nothing
    }
}

contract NFTMarketplaceTest is Test {
    NFTMarketplace public marketplace;
    MockEncryptedERC721 public mockNFT;

    address public owner = address(0x1);
    address public buyer1 = address(0x2);
    address public buyer2 = address(0x3);
    address public seller = address(0x4);

    uint256 constant OFFER_PRICE_1 = 1 ether;
    uint256 constant OFFER_PRICE_2 = 2 ether;
    uint256 constant OFFER_PRICE_3 = 0.5 ether;

    function setUp() public {
        // Deploy mock NFT contract
        mockNFT = new MockEncryptedERC721();

        // Deploy marketplace as owner
        vm.prank(owner);
        marketplace = new NFTMarketplace(address(mockNFT));

        // Give test accounts some ETH
        vm.deal(buyer1, 10 ether);
        vm.deal(buyer2, 10 ether);
        vm.deal(seller, 10 ether);
    }

    /*//////////////////////////////////////////////////////////////
                            CREATE OFFER TESTS
    //////////////////////////////////////////////////////////////*/

    function testCreateFirstOffer() public {
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // Check offer was created correctly
        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, buyer1);
        assertEq(price, OFFER_PRICE_1);

        // Check currentOffers incremented
        assertEq(marketplace.currentOffers(), 1);

        // Check no empty slots
        vm.expectRevert();
        marketplace.pointerEmptyOffers(0);
    }

    function testCreateMultipleOffers() public {
        // Create first offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // Create second offer
        vm.prank(buyer2);
        marketplace.createOffer{value: OFFER_PRICE_2}();

        // Check both offers exist
        (address buyer1_stored, uint256 price1) = marketplace.offers(0);
        (address buyer2_stored, uint256 price2) = marketplace.offers(1);

        assertEq(buyer1_stored, buyer1);
        assertEq(price1, OFFER_PRICE_1);
        assertEq(buyer2_stored, buyer2);
        assertEq(price2, OFFER_PRICE_2);
        assertEq(marketplace.currentOffers(), 2);
    }

    function testCreateOfferReuseEmptySlot() public {
        // Create two offers
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        vm.prank(buyer2);
        marketplace.createOffer{value: OFFER_PRICE_2}();

        assertEq(marketplace.currentOffers(), 2);

        // Cancel first offer (creates empty slot)
        vm.prank(buyer1);
        marketplace.cancelOffer(0);

        // Create new offer - should reuse slot 0
        vm.prank(seller);
        marketplace.createOffer{value: OFFER_PRICE_3}();

        // Should reuse slot 0, not increment currentOffers
        assertEq(marketplace.currentOffers(), 2);

        // Check slot 0 has new offer
        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, seller);
        assertEq(price, OFFER_PRICE_3);

        // Check slot 1 still has original offer
        (address buyer2_stored, uint256 price2) = marketplace.offers(1);
        assertEq(buyer2_stored, buyer2);
        assertEq(price2, OFFER_PRICE_2);
    }

    function testCreateOfferFailsWithZeroValue() public {
        vm.prank(buyer1);
        vm.expectRevert("Offer must be > 0");
        marketplace.createOffer{value: 0}();
    }

    function testCreateOfferUpdatesBalance() public {
        uint256 balanceBefore = buyer1.balance;

        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        uint256 balanceAfter = buyer1.balance;
        assertEq(balanceBefore - balanceAfter, OFFER_PRICE_1);
    }

    /*//////////////////////////////////////////////////////////////
                            CANCEL OFFER TESTS
    //////////////////////////////////////////////////////////////*/

    function testCancelOffer() public {
        // Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        uint256 balanceBefore = buyer1.balance;

        // Cancel offer
        vm.prank(buyer1);
        marketplace.cancelOffer(0);

        // Check offer was cleared
        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, address(0));
        assertEq(price, 0);

        // Check refund received
        uint256 balanceAfter = buyer1.balance;
        assertEq(balanceAfter - balanceBefore, OFFER_PRICE_1);

        // Check empty slot was added
        assertEq(marketplace.pointerEmptyOffers(0), 0);
    }

    function testCancelOfferOnlyBuyer() public {
        // Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // Try to cancel from different address
        vm.prank(buyer2);
        vm.expectRevert();
        marketplace.cancelOffer(0);

        // Original buyer should still be able to cancel
        vm.prank(buyer1);
        marketplace.cancelOffer(0);
    }

    function testCancelOfferInvalidId() public {
        vm.prank(buyer1);
        vm.expectRevert("Invalid offer ID");
        marketplace.cancelOffer(0);

        // Create one offer
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // Try to cancel non-existent offer
        vm.expectRevert("Invalid offer ID");
        marketplace.cancelOffer(1);
    }

    function testCancelOfferAlreadyCancelled() public {
        // Create and cancel offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        vm.prank(buyer1);
        marketplace.cancelOffer(0);

        // Try to cancel again
        vm.prank(buyer1);
        vm.expectRevert();
        marketplace.cancelOffer(0);
    }

    function testCancelOfferHandlesEmptySlots() public {
        // Create three offers
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        vm.prank(buyer2);
        marketplace.createOffer{value: OFFER_PRICE_2}();

        vm.prank(seller);
        marketplace.createOffer{value: OFFER_PRICE_3}();

        // Cancel middle offer
        vm.prank(buyer2);
        marketplace.cancelOffer(1);

        // Cancel first offer
        vm.prank(buyer1);
        marketplace.cancelOffer(0);

        // Should have two empty slots now
        assertEq(marketplace.pointerEmptyOffers(0), 1);
        assertEq(marketplace.pointerEmptyOffers(1), 0);

        // Create new offer - should reuse last empty slot (0)
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // Check it used slot 0
        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, buyer1);
        assertEq(price, OFFER_PRICE_1);

        // Should only have one empty slot left
        assertEq(marketplace.pointerEmptyOffers(0), 1);
        vm.expectRevert();
        marketplace.pointerEmptyOffers(1);
    }

    /*//////////////////////////////////////////////////////////////
                            INTEGRATION TESTS
    //////////////////////////////////////////////////////////////*/

    function testCreateCancelCreateCycle() public {
        // Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();
        assertEq(marketplace.currentOffers(), 1);

        // Cancel offer
        vm.prank(buyer1);
        marketplace.cancelOffer(0);

        // Create new offer (should reuse slot)
        vm.prank(buyer2);
        marketplace.createOffer{value: OFFER_PRICE_2}();

        // Should still have currentOffers = 1
        assertEq(marketplace.currentOffers(), 1);

        // Check new offer in slot 0
        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, buyer2);
        assertEq(price, OFFER_PRICE_2);
    }

    function testMultipleCancellationsAndCreations() public {
        // Create 5 offers
        for (uint i = 0; i < 5; i++) {
            vm.prank(address(uint160(100 + i)));
            vm.deal(address(uint160(100 + i)), 10 ether);
            marketplace.createOffer{value: 1 ether}();
        }

        assertEq(marketplace.currentOffers(), 5);

        // Cancel offers 1, 2, 4
        vm.prank(address(101));
        marketplace.cancelOffer(1);

        vm.prank(address(102));
        marketplace.cancelOffer(2);

        vm.prank(address(104));
        marketplace.cancelOffer(4);

        // Create 2 new offers - should reuse slots 4, 2 (LIFO order)
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        vm.prank(buyer2);
        marketplace.createOffer{value: OFFER_PRICE_2}();

        // Check slot reuse
        (address buyer4, uint256 price4) = marketplace.offers(4);
        assertEq(buyer4, buyer1);
        assertEq(price4, OFFER_PRICE_1);

        (address buyer2_stored, uint256 price2) = marketplace.offers(2);
        assertEq(buyer2_stored, buyer2);
        assertEq(price2, OFFER_PRICE_2);

        // Should still have one empty slot (1)
        assertEq(marketplace.pointerEmptyOffers(0), 1);
    }

    /*//////////////////////////////////////////////////////////////
                            EDGE CASE TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzzCreateOffer(uint256 amount) public {
        vm.assume(amount > 0 && amount <= 10 ether);
        vm.deal(buyer1, amount);

        vm.prank(buyer1);
        marketplace.createOffer{value: amount}();

        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, buyer1);
        assertEq(price, amount);
    }

    function testFuzzCancelOffer(uint8 numOffers) public {
        vm.assume(numOffers > 0 && numOffers <= 10);

        // Create offers
        for (uint i = 0; i < numOffers; i++) {
            address buyerAddr = address(uint160(1000 + i));
            vm.deal(buyerAddr, 10 ether);
            vm.prank(buyerAddr);
            marketplace.createOffer{value: 1 ether}();
        }

        // Cancel random offer
        uint256 offerToCancel = numOffers / 2;
        address buyerToCancel = address(uint160(1000 + offerToCancel));

        vm.prank(buyerToCancel);
        marketplace.cancelOffer(offerToCancel);

        // Check offer was cancelled
        (address buyer, uint256 price) = marketplace.offers(offerToCancel);
        assertEq(buyer, address(0));
        assertEq(price, 0);
    }

    /*//////////////////////////////////////////////////////////////
                            FULFILL OFFER TESTS
    //////////////////////////////////////////////////////////////*/

    function testFulfillOfferSuccess() public {
        // Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        uint256 sellerBalanceBefore = seller.balance;

        // Fulfill offer
        vm.prank(seller);
        marketplace.fulfillOffer(
            0, // offerId
            seller, // from
            buyer1, // to
            123, // tokenId
            [uint256(0), uint256(0)], // _pA
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]], // _pB
            [uint256(0), uint256(0)], // _pC
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] // _pubSignals
        );

        // Check offer was cleared
        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, address(0));
        assertEq(price, 0);

        // Check seller received payment
        uint256 sellerBalanceAfter = seller.balance;
        assertEq(sellerBalanceAfter - sellerBalanceBefore, OFFER_PRICE_1);

        // Check empty slot was added
        assertEq(marketplace.pointerEmptyOffers(0), 0);
    }

    function testFulfillOfferInvalidOfferId() public {
        // Try to fulfill non-existent offer
        vm.prank(seller);
        vm.expectRevert("Invalid offer ID");
        marketplace.fulfillOffer(
            0,
            seller,
            buyer1,
            123,
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );

        // Create offer then try ID out of bounds
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        vm.prank(seller);
        vm.expectRevert("Invalid offer ID");
        marketplace.fulfillOffer(
            1,
            seller,
            buyer1,
            123,
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );
    }

    function testFulfillOfferCannotSellToSelf() public {
        // Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // Try to fulfill own offer
        vm.prank(buyer1);
        vm.expectRevert();
        marketplace.fulfillOffer(
            0,
            buyer1,
            buyer1,
            123,
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );
    }

    function testFulfillOfferEmptySlot() public {
        // Create and cancel offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        vm.prank(buyer1);
        marketplace.cancelOffer(0);

        // Try to fulfill cancelled offer
        vm.prank(seller);
        vm.expectRevert();
        marketplace.fulfillOffer(
            0,
            seller,
            buyer1,
            123,
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );
    }

    function testFulfillOfferOnlyTokenOwner() public {
        // Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // Try to fulfill with wrong 'from' address
        vm.prank(seller);
        vm.expectRevert("Only token owner can fulfill");
        marketplace.fulfillOffer(
            0,
            buyer1,
            buyer1,
            123, // from = buyer2, but seller is msg.sender
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );
    }

    function testFulfillOfferMultipleOffers() public {
        // Create multiple offers
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        vm.prank(buyer2);
        marketplace.createOffer{value: OFFER_PRICE_2}();

        // Fulfill second offer
        uint256 sellerBalanceBefore = seller.balance;

        vm.prank(seller);
        marketplace.fulfillOffer(
            1,
            seller,
            buyer2,
            456,
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );

        // Check seller received correct payment
        assertEq(seller.balance - sellerBalanceBefore, OFFER_PRICE_2);

        // Check first offer still exists
        (address buyer1_stored, uint256 price1) = marketplace.offers(0);
        assertEq(buyer1_stored, buyer1);
        assertEq(price1, OFFER_PRICE_1);

        // Check second offer was cleared
        (address buyer2_stored, uint256 price2) = marketplace.offers(1);
        assertEq(buyer2_stored, address(0));
        assertEq(price2, 0);
    }

    function testFulfillOfferSlotReuse() public {
        // Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // Fulfill offer
        vm.prank(seller);
        marketplace.fulfillOffer(
            0,
            seller,
            buyer1,
            123,
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );

        // Create new offer - should reuse slot 0
        vm.prank(buyer2);
        marketplace.createOffer{value: OFFER_PRICE_2}();

        // Should reuse slot 0
        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, buyer2);
        assertEq(price, OFFER_PRICE_2);
        assertEq(marketplace.currentOffers(), 1);
    }

    function testFulfillOfferEthTransferFailure() public {
        // Create a contract that rejects ETH to test transfer failure
        RejectETH rejectContract = new RejectETH();

        // Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // Try to fulfill with contract that rejects ETH
        vm.prank(address(rejectContract));
        vm.expectRevert("Transfer failed");
        marketplace.fulfillOffer(
            0,
            address(rejectContract),
            buyer1,
            123,
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );

        // Offer should still exist after failed transfer
        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, buyer1);
        assertEq(price, OFFER_PRICE_1);
    }

    /*//////////////////////////////////////////////////////////////
                            INTEGRATION TESTS
    //////////////////////////////////////////////////////////////*/

    function testFullWorkflow() public {
        // 1. Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_1}();

        // 0 Slot : Offer 1

        // 2. Create second offer
        vm.prank(buyer2);
        marketplace.createOffer{value: OFFER_PRICE_2}();

        // 0 Slot : Offer 1
        // 1 Slot : Offer 2

        // 3. Cancel first offer
        vm.prank(buyer1);
        marketplace.cancelOffer(0);

        // 0 Slot : Empty
        // 1 Slot : Offer 2

        // 4. Fulfill second offer
        uint256 sellerBalanceBefore = seller.balance;
        vm.prank(seller);
        marketplace.fulfillOffer(
            1,
            seller,
            buyer2,
            789,
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );

        // 0 Slot : Empty
        // 1 Slot : Empty

        // 5. Create new offer - should reuse slot 1 because it was cleared last
        vm.prank(buyer1);
        marketplace.createOffer{value: OFFER_PRICE_3}();

        // 0 Slot : Empty
        // 1 Slot : Offer 3

        // Verify final state
        assertEq(seller.balance - sellerBalanceBefore, OFFER_PRICE_2);
        assertEq(marketplace.currentOffers(), 2);

        // Slot 0 should be empty, slot 1 should have new offer
        (address buyer0, uint256 price0) = marketplace.offers(0);
        assertEq(buyer0, address(0));
        assertEq(price0, 0);

        (address buyer1_stored, uint256 price1) = marketplace.offers(1);
        assertEq(buyer1_stored, buyer1);
        assertEq(price1, OFFER_PRICE_3);
    }

    /*//////////////////////////////////////////////////////////////
                            EDGE CASE TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzzFulfillOffer(uint256 amount) public {
        vm.assume(amount > 0 && amount <= 10 ether);
        vm.deal(buyer1, amount);

        // Create offer
        vm.prank(buyer1);
        marketplace.createOffer{value: amount}();

        uint256 sellerBalanceBefore = seller.balance;

        // Fulfill offer
        vm.prank(seller);
        marketplace.fulfillOffer(
            0,
            seller,
            buyer1,
            123,
            [uint256(0), uint256(0)],
            [[uint256(0), uint256(0)], [uint256(0), uint256(0)]],
            [uint256(0), uint256(0)],
            [uint256(0), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        );

        // Check payment
        assertEq(seller.balance - sellerBalanceBefore, amount);

        // Check offer cleared
        (address buyer, uint256 price) = marketplace.offers(0);
        assertEq(buyer, address(0));
        assertEq(price, 0);
    }
}

// Helper contract for testing ETH transfer failures
contract RejectETH {
    receive() external payable {
        revert("No ETH accepted");
    }
}
