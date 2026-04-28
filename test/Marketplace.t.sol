// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import "../src/Marketplace.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC721/ERC721.sol";

// creation of a NFT contract
contract MockNFT is ERC721 {
    constructor() ERC721("MockNFT", "MNFT") {}
    function mint(address to_, uint256 tokenId_) external {
        _mint(to_, tokenId_);
    }
}

contract NFTMarketplaceTest is Test {
    Marketplace marketplace;
    MockNFT nft;
    address deployer = vm.addr(1);
    address user = vm.addr(2);
    address user2 = vm.addr(3);
    uint256 tokenId = 0;
    uint256 price = 1;

    // creation of the marketplace and the nft as deployer
    function setUp() public {
        vm.startPrank(deployer);
        marketplace = new Marketplace();
        nft = new MockNFT();
        vm.stopPrank();

        // mint of nft with user
        vm.startPrank(user);
        nft.mint(user, tokenId);
        vm.stopPrank();
    }

    function testMintNft() public view {
        address owner = nft.ownerOf(tokenId);
        assert(owner == user);
    }

    // listNft price should revert if equal to 0
    function testShouldRevertIfPriceIsZero() public {
        vm.startPrank(user);
        vm.expectRevert("The nft cannot be free");
        marketplace.listNft(address(nft), tokenId, 0);
        vm.stopPrank();
    }

    // listNFT should revert if the sender is not the owner of the nft
    function testShouldRevertIfNotOwner() public {
        vm.startPrank(deployer);
        vm.expectRevert("You are not the owner");
        marketplace.listNft(address(nft), tokenId, price);
        vm.stopPrank();
    }

    // listNFT test function  works. the minted nft should have address(0) before being listed, 
    // the listed nft should have different seller after being listed.
    function testListNFTCorreclty() public {
        vm.startPrank(user);
        (address sellerBefore,,,) = marketplace.listing(address(nft), tokenId);
        marketplace.listNft(address(nft), tokenId, price);
        (address sellerAfter,,,) = marketplace.listing(address(nft), tokenId);
        assert(sellerBefore == address(0) && sellerAfter == user);
        vm.stopPrank();
    }

    // cancelList test should revert if attempt to list a nft that sender doesnt own
    function testCancelListShouldRevertIfNotOwner() public {
        vm.startPrank(user);
        marketplace.listNft(address(nft), tokenId, price);
        vm.stopPrank();

        vm.startPrank(user2);
        vm.expectRevert("you are not the owner");
        marketplace.cancelList(address(nft), tokenId);
        vm.stopPrank();
    }
    
    // cancelList shoud work
    function testCancelListShouldWorkCorrectly() public {
        vm.startPrank(user);
        marketplace.listNft(address(nft), tokenId, price);
        marketplace.cancelList(address(nft), tokenId);
        (address seller,,,) = marketplace.listing(address(nft), tokenId);
        assert(address(seller) == address(0));
        vm.stopPrank();
    }
    
    // buyNFT should revert if trying to buy unlisted nft
    function testCanNotBuyUnlistedNFT() public {
        vm.startPrank(user);
        vm.expectRevert("Listing not exists");
        marketplace.buyNft(address(nft), tokenId);
        vm.stopPrank();
    }

    function testCanNotBuyWithIncorrectPay() public {
        vm.startPrank(user);
        marketplace.listNft(address(nft), tokenId, price);
        vm.stopPrank();

        vm.startPrank(user2);
        vm.deal(user2, 1 ether);
        vm.expectRevert("Incorrect price");
        marketplace.buyNft{value: 1 ether}(address(nft), tokenId);
        vm.stopPrank();
    }

    function testShouldBuyNFTCorrectly() public {
        vm.startPrank(user);
        marketplace.listNft(address(nft), tokenId, price);
        // need to approve the sell
        nft.approve(address(marketplace), tokenId);
        vm.stopPrank();

        vm.startPrank(user2);
        vm.deal(user2, 1 ether);

        uint256 balanceBefore = address(user).balance;
        address ownerBefore = nft.ownerOf(tokenId);
        (address sellerBefore,,,) = marketplace.listing(address(nft), tokenId);
        // need to add the price of the nft
        marketplace.buyNft{value: price}(address(nft), tokenId);
        uint256 balanceAfter = address(user).balance;
        address ownerAfter = nft.ownerOf(tokenId);
        (address sellerAfter,,,) = marketplace.listing(address(nft), tokenId);
        assert(balanceAfter == balanceBefore + price);
        assert(ownerBefore == user && ownerAfter == user2);
        assert(sellerBefore == user && sellerAfter == address(0));
        vm.stopPrank();
    }
}
