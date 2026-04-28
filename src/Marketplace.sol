// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "../lib/openzeppelin-contracts/contracts/token/ERC721/IERC721.sol";
import "../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";

contract Marketplace is ReentrancyGuard {
    // variables
    // un objeto con el vendedor, la direccion del NFT, el numero del token y el precio.
    struct Nft {
        address seller;
        address nftAddress;
        uint256 tokenId;
        uint256 price;
    }

    // un listado que asocia los datos del NFT con la direccion del NFT
    // listing[nftAddress][tokenid]
    mapping(address => mapping(uint256 => Nft)) public listing;

    // Events
    // eventos para cada funcion
    event NFTListed(
        address indexed seller,
        address indexed nftAddress,
        uint256 indexed tokenId,
        uint256 price
    );
    event NFTSold(
        address indexed buyer,
        address indexed seller,
        address indexed nftAddress,
        uint256 tokenId,
        uint256 price
    );
    event NFTCancelled(
        address indexed seller,
        address indexed nftAddress,
        uint256 indexed tokenId
    );

    constructor() {}

    // Functions
    /* 
    listNft: El usuario aprueba que el Marketplace gestione su NFT y lo pone en venta a un precio determinado.
    argumentos: nftAddress, tokenId, price
    visibilidad:external seguridad:desechable abonable esteril
    exigir que el token no sea gratis y que la cartera que lo envia sea el dueño
    crear el objeto del NFT
    asociar el objeto a la direccion del NFT
    registrar evento
    */
    function listNft(
        address nftAddress_,
        uint256 tokenId_,
        uint256 price_
    ) external nonReentrant {
        require(price_ > 0, "The nft cannot be free");
        address owner_ = IERC721(nftAddress_).ownerOf(tokenId_);
        require(owner_ == msg.sender, "You are not the owner");

        Nft memory nft_ = Nft({
            seller: msg.sender,
            nftAddress: nftAddress_,
            tokenId: tokenId_,
            price: price_
        });

        listing[nftAddress_][tokenId_] = nft_;
        emit NFTListed(msg.sender, nftAddress_, tokenId_, price_);
    }

    /*
    BuyNft, recibe el pago, transfiere el NFT al comprador y envía el dinero al vendedor.
    Argumentos: nftAddress, tokenId, price
    visibilidad:external seguridad:desechable abonable esteril 
    carga en memoria el NFT
    exige que cueste algo y que el monto abonado sea igual al precio
    borrar el NFT del estado 
    hacer transferencia segura del NFT en memoria
    enviar fondos enviados al vendedor
    exigir el exito de la operacion o revertir la operacion
    registrar evento
    */
    function buyNft(
        address nftAddress_,
        uint256 tokenId_
    ) external payable nonReentrant {
        Nft memory nft_ = listing[nftAddress_][tokenId_];
        require(nft_.price > 0, "Listing not exists");
        require(msg.value == nft_.price, "Incorrect price");
        delete listing[nftAddress_][tokenId_];

        IERC721(nftAddress_).safeTransferFrom(
            nft_.seller,
            msg.sender,
            nft_.tokenId
        );

        (bool success, ) = nft_.seller.call{value: nft_.price}("");
        require(success, "Fail");
        emit NFTSold(
            msg.sender,
            nft_.seller,
            nft_.nftAddress,
            nft_.tokenId,
            nft_.price
        );
    }

    /*
    CancelList, Permite al dueño retirar su NFT del mercado antes de que sea comprado.
    visibilidad:external seguridad:desechable noabonable esteril
    argumentos: nftAdress_, tokenId_
    memorizar el nft
    exigir que el emisor sea el vendedor
    */
    function cancelList(
        address nftAddress_,
        uint256 tokenId_
    ) external nonReentrant {
        Nft memory nft_ = listing[nftAddress_][tokenId_];
        require(msg.sender == nft_.seller, "you are not the owner");
        delete listing[nftAddress_][tokenId_];
        emit NFTCancelled(msg.sender, nft_.nftAddress, nft_.tokenId);
    }
}
