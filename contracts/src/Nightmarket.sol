// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.13;
import {EncryptedERC721} from "./EncryptedERC721.sol";
import {Owned} from "../lib/solmate/src/auth/Owned.sol";

/// @notice Decentralized marketplace for trading Cipher NFTs with encrypted data
/// @dev Implements offer-based trading with ZK-verified transfers that re-encrypt data for buyers
/// @author plsdlr
contract NFTMarketplace is Owned {
    event OfferCreated(
        uint256 indexed offerId,
        address indexed buyer,
        uint256 price
    );
    /// @notice Maps offer IDs to their corresponding offer details
    mapping(uint256 => Offer) public offers;

    /// @notice Allows the owner to shut down the market while people can still withdraw
    bool public marketOpen;

    /// @dev Reference to the EncryptedERC721 contract
    EncryptedERC721 private erc721Cipher;

    /// @notice Counter for total offers created (including cancelled ones)
    uint256 public currentOffers;

    /// @notice Stack of cancelled offer IDs available for reuse
    /// @dev Using a stack to efficiently reuse cancelled offer slots
    uint256[] public pointerEmptyOffers;

    /// @notice Structure representing a buy offer
    /// @dev An offer with price 0 and buyer address(0) is considered cancelled/empty
    struct Offer {
        /// @dev Address of the buyer making the offer
        address buyer;
        /// @dev Offer price in wei
        uint256 price;
    }

    /// @notice Initializes the marketplace with the EncryptedERC721 contract address
    /// @param _ERC721CipherAddress Address of the EncryptedERC721 contract
    constructor(address _ERC721CipherAddress) Owned(msg.sender) {
        require(_ERC721CipherAddress != address(0), "Invalid ERC721 address");
        erc721Cipher = EncryptedERC721(_ERC721CipherAddress);
        marketOpen = true;
    }

    // ============================================================
    //                    ADMIN FUNCTIONS
    // ============================================================

    /// @notice Updates the EncryptedERC721 contract address
    /// @dev Only callable by contract owner
    /// @param newAddress New EncryptedERC721 contract address
    function changeERC721Implementation(address newAddress) external onlyOwner {
        erc721Cipher = EncryptedERC721(newAddress);
    }

    /// @notice Function to stop the Fullfilling
    /// @dev Only callable by contract owner
    function setMarket(bool _setMarket) external onlyOwner {
        marketOpen = _setMarket;
    }

    // ============================================================
    //                    OFFER MANAGEMENT
    // ============================================================

    /// @notice Creates a new buy offer
    /// @dev Reuses cancelled offer slots when available, otherwise creates new slot
    /// @dev Sent ETH becomes the offer price locked in the contract
    function createOffer() external payable returns (uint256 offerId) {
        require(msg.value > 0, "Offer must be > 0");

        require(marketOpen == true, "Market Closed");

        if (pointerEmptyOffers.length == 0) {
            // No empty slots, create new offer at next index
            offers[currentOffers] = Offer({
                buyer: msg.sender,
                price: msg.value
            });
            offerId = currentOffers;
            currentOffers++;
        } else {
            // Reuse the most recently cancelled offer slot
            offers[pointerEmptyOffers[pointerEmptyOffers.length - 1]] = Offer({
                buyer: msg.sender,
                price: msg.value
            });
            offerId = pointerEmptyOffers[pointerEmptyOffers.length - 1];
            pointerEmptyOffers.pop();
        }
        emit OfferCreated(offerId, msg.sender, msg.value);
        return offerId;
    }

    /// @notice Cancels an existing offer and refunds the buyer
    /// @dev Only callable by the original buyer, follows checks-effects-interactions pattern
    /// @param offerId ID of the offer to cancel
    function cancelOffer(uint256 offerId) external {
        require(offerId < currentOffers, "Invalid offer ID");
        require(msg.sender == offers[offerId].buyer, "Only buyer can cancel");
        require(offers[offerId].price != 0, "Offer already cancelled");

        uint256 refundAmount = offers[offerId].price;

        // State changes BEFORE external call (CEI pattern)
        offers[offerId] = Offer({buyer: address(0), price: 0});
        pointerEmptyOffers.push(offerId);

        // External call last to prevent reentrancy
        (bool success, ) = payable(msg.sender).call{value: refundAmount}("");
        require(success, "Refund failed");
    }

    /// @notice Fulfills an offer by selling an NFT to the buyer
    /// @dev Validates offer, pays seller, clears offer, then executes ZK-verified transfer
    /// @param offerId ID of the offer to fulfill
    /// @param from Seller address (must be msg.sender and current token owner)
    /// @param to Buyer address (must match offer.buyer)
    /// @param id Token ID being sold
    /// @param _pA ZK proof parameter A for re-encryption
    /// @param _pB ZK proof parameter B for re-encryption
    /// @param _pC ZK proof parameter C for re-encryption
    /// @param _pubSignals Public signals for ZK proof including buyer's public key
    function fulfillOffer(
        uint256 offerId,
        address from,
        address to,
        uint256 id,
        uint[2] calldata _pA,
        uint[2][2] calldata _pB,
        uint[2] calldata _pC,
        uint[13] calldata _pubSignals
    ) external {
        require(offerId < currentOffers, "Invalid offer ID");
        require(msg.sender != offers[offerId].buyer, "Cannot sell to yourself");
        require(offers[offerId].price != 0, "Offer cancelled or empty");
        require(offers[offerId].buyer != address(0), "Invalid buyer");
        require(from == msg.sender, "Only token owner can fulfill");

        require(marketOpen == true, "Market Closed");

        require(to == offers[offerId].buyer, "Recipient must be offer buyer");

        // Store offer data BEFORE clearing (CEI pattern)
        Offer memory offer = offers[offerId];

        // Clear the offer and mark slot as reusable
        offers[offerId] = Offer({buyer: address(0), price: 0});
        pointerEmptyOffers.push(offerId);

        // Pay the seller
        (bool success, ) = payable(msg.sender).call{value: offer.price}("");
        require(success, "Transfer failed");

        // Execute ZK-verified transfer with re-encryption for buyer
        erc721Cipher.verifiedTransferFrom(
            from,
            to,
            id,
            _pA,
            _pB,
            _pC,
            _pubSignals
        );
    }

    // ============================================================
    //                      VIEW FUNCTIONS
    // ============================================================

    /// @notice Retrieves active offers within a specified range
    /// @dev Filters out cancelled offers (buyer == address(0)), returns resized arrays
    /// @param start Starting offer ID (inclusive)
    /// @param end Ending offer ID (exclusive)
    /// @return offerIds Array of active offer IDs in the range
    /// @return activeOffers Array of corresponding offer details
    function getOffers(
        uint256 start,
        uint256 end
    )
        external
        view
        returns (uint256[] memory offerIds, Offer[] memory activeOffers)
    {
        require(start < currentOffers, "Start exceeds current offers");
        require(end <= currentOffers, "End exceeds current offers");
        require(start < end, "Invalid range");

        offerIds = new uint256[](end - start);
        activeOffers = new Offer[](end - start);

        uint arraySize = 0;
        for (uint256 i = start; i < end; i++) {
            if (offers[i].buyer != address(0)) {
                offerIds[arraySize] = i;
                activeOffers[arraySize] = offers[i];
                arraySize = arraySize + 1;
            }
        }

        // Resize arrays to actual count of active offers
        assembly {
            mstore(offerIds, arraySize)
            mstore(activeOffers, arraySize)
        }
    }

    /// @notice Retrieves all active offers made by a specific buyer
    /// @dev Scans all offers and filters by buyer address, returns resized arrays
    /// @param buyer Address of the buyer to query offers for
    /// @return offerIds Array of offer IDs created by the buyer
    /// @return userOffers Array of corresponding offer details
    function getOffersByAddress(
        address buyer
    )
        external
        view
        returns (uint256[] memory offerIds, Offer[] memory userOffers)
    {
        // Pre-allocate maximum possible size
        offerIds = new uint256[](currentOffers);
        userOffers = new Offer[](currentOffers);

        uint256 arraySize = 0;
        for (uint256 i = 0; i < currentOffers; i++) {
            if (offers[i].buyer == buyer) {
                offerIds[arraySize] = i;
                userOffers[arraySize] = offers[i];
                arraySize++;
            }
        }

        // Resize arrays to actual count of buyer's offers
        assembly {
            mstore(offerIds, arraySize)
            mstore(userOffers, arraySize)
        }
    }
}
