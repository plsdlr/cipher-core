pragma circom 2.0.0;

include "ecdh.circom";
include "poseidon-cipher.circom";
include "babyjub.circom";


template EcdhPoseidonCipherKeyDerivationTransfer(){


    component verifyNewCipher = EcdhPoseidonEncrypt();

    component verifyOldCipher = EcdhPoseidonDecrypt(); 

    signal input myPrivateKey;
    //signal input newReciverPublicKey[2];

    signal input oldSenderPublicKey[2];
    signal input newReciverPublicKey[2];

    /// the shared computed key from offchain computation
    signal input newResultKey[2];
    signal input oldResultKey[2];

    // input signals for PoseidonEncryption
    signal input newMessage[3];
    signal input oldMessage[3];
    signal input newNonce;
    signal input oldNonce;
    signal input newComputedCipherText[4];
    signal input oldComputedCipherText[4];

    signal input myPublicKey[2];
    // signal input for publicKey

    // check if priv key matches pub key

    component pubKeyFromPriv = BabyPbk();
    pubKeyFromPriv.in <== myPrivateKey;

    myPublicKey[0] === pubKeyFromPriv.Ax;
    myPublicKey[1] === pubKeyFromPriv.Ay;

    
    //decrypt old cipher and compare message

    verifyOldCipher.myPrivateKey <== myPrivateKey;
    verifyOldCipher.senderPublicKey <== oldSenderPublicKey;
    verifyOldCipher.resultKey <== oldResultKey;
    verifyOldCipher.nonce <== oldNonce;
    verifyOldCipher.oldCipherText <== oldComputedCipherText;

    verifyOldCipher.computedMessage === oldMessage;

    // encrypt new message and check cipher

    verifyNewCipher.myPrivateKey <== myPrivateKey;
    verifyNewCipher.reciverPublicKey <== newReciverPublicKey;
    verifyNewCipher.resultKey <== newResultKey;
    verifyNewCipher.message <== newMessage;
    verifyNewCipher.nonce <== newNonce;
    verifyNewCipher.computedCipherText <== newComputedCipherText;

    verifyNewCipher.ciphertext === newComputedCipherText;

}




template EcdhPoseidonCipherTransfer() {

    component verifyNewCipher = EcdhPoseidonEncrypt();

    component verifyOldCipher = EcdhPoseidonDecrypt(); 

    signal input myPrivateKey;
    //signal input newReciverPublicKey[2];

    signal input oldSenderPublicKey[2];
    signal input newReciverPublicKey[2];

    /// the shared computed key from offchain computation
    signal input newResultKey[2];
    signal input oldResultKey[2];

    // input signals for PoseidonEncryption
    signal input newMessage[3];
    signal input oldMessage[3];
    signal input newNonce;
    signal input oldNonce;
    signal input newComputedCipherText[4];
    signal input oldComputedCipherText[4];

    
    //decrypt old cipher and compare message

    verifyOldCipher.myPrivateKey <== myPrivateKey;
    verifyOldCipher.senderPublicKey <== oldSenderPublicKey;
    verifyOldCipher.resultKey <== oldResultKey;
    verifyOldCipher.nonce <== oldNonce;
    verifyOldCipher.oldCipherText <== oldComputedCipherText;

    verifyOldCipher.computedMessage === oldMessage;

    //check if the message is still the same
    //newMessage === oldMessage;

    // encrypt new message and check cipher

    verifyNewCipher.myPrivateKey <== myPrivateKey;
    verifyNewCipher.reciverPublicKey <== newReciverPublicKey;
    verifyNewCipher.resultKey <== newResultKey;
    verifyNewCipher.message <== newMessage;
    verifyNewCipher.nonce <== newNonce;
    verifyNewCipher.computedCipherText <== newComputedCipherText;

    verifyNewCipher.ciphertext === newComputedCipherText;
}


template EcdhPoseidonCipherTransferOnlyEncrypt() {
    component verifyNewCipher = EcdhPoseidonEncrypt();
    component verifyOldCipher = EcdhPoseidonEncrypt();

    signal input myPrivateKey;
    signal input newReciverPublicKey[2];

    signal input oldSenderPublicKey[2];

    /// the shared computed key from offchain computation
    signal input newResultKey[2];
    signal input oldResultKey[2];

    // input signals for PoseidonEncryption
    signal input newMessage[1];
    signal input oldMessage[1];
    signal input newNonce;
    signal input oldNonce;

    signal input newComputedCipherText[4];
    signal input oldComputedCipherText[4];

    //check if the message is still the same
    newMessage === oldMessage;

    // connect values to circuit to verify old cipherdata
    verifyOldCipher.myPrivateKey <== myPrivateKey;
    verifyOldCipher.reciverPublicKey[0] <== oldSenderPublicKey[0];
    verifyOldCipher.reciverPublicKey[1] <== oldSenderPublicKey[1];

    verifyOldCipher.resultKey[0] <== oldResultKey[0];
    verifyOldCipher.resultKey[1] <== oldResultKey[1];

    verifyOldCipher.message <== oldMessage;
    verifyOldCipher.nonce <== oldNonce;
    verifyOldCipher.computedCipherText <== oldComputedCipherText;

    //connect values to circuit to verify new cipherdata

    verifyNewCipher.myPrivateKey <== myPrivateKey;
    verifyNewCipher.reciverPublicKey[0] <== newReciverPublicKey[0];
    verifyNewCipher.reciverPublicKey[1] <== newReciverPublicKey[1];

    verifyNewCipher.resultKey[0] <== newResultKey[0];
    verifyNewCipher.resultKey[1] <== newResultKey[1];

    verifyNewCipher.message <== newMessage;
    verifyNewCipher.nonce <== newNonce;
    verifyNewCipher.computedCipherText <== newComputedCipherText;

}


template EcdhPoseidonDecrypt() {
    // Create instance of Ecdh template
    component ecdh = Ecdh();

    component poseidonDecrypt = PoseidonDecrypt(3); 
    
    // input signals for ecdh
    signal input myPrivateKey;
    signal input senderPublicKey[2];

    /// the shared computed key from offchain computation
    signal input resultKey[2];

    /// the verifiable computed key 
    signal computedSharedKey[2];

    // input signals for PoseidonEncryption
    //signal input message[3];
    signal input nonce;

    signal input oldCipherText[4];

    signal output computedMessage[3];

    // Connect the signals to ecdh
    ecdh.privateKey <== myPrivateKey;
    ecdh.publicKey[0] <== senderPublicKey[0];
    ecdh.publicKey[1] <== senderPublicKey[1];
    computedSharedKey[0] <== ecdh.sharedKey[0];
    computedSharedKey[1] <== ecdh.sharedKey[1];

    // check if the resaults is same as offchain computation
    resultKey[0] === computedSharedKey[0];
    resultKey[1] === computedSharedKey[1];

    poseidonDecrypt.ciphertext <== oldCipherText;
    poseidonDecrypt.nonce <== nonce;
    poseidonDecrypt.key <== [resultKey[0],resultKey[1]];

    //message === poseidonDecrypt.decrypted;

    computedMessage <== poseidonDecrypt.decrypted;

}


template EcdhPoseidonEncrypt() {
    // Create instance of Ecdh template
    component ecdh = Ecdh();
    // initalizing the template with one signal
    component poseidonEncrypt = PoseidonEncrypt(3); 
    
    // input signals for ecdh
    signal input myPrivateKey;
    signal input reciverPublicKey[2];

    /// the shared computed key from offchain computation
    signal input resultKey[2];

    /// the verifiable computed key 
    signal computedSharedKey[2];

    // input signals for PoseidonEncryption
    signal input message[3];
    signal input nonce;

    signal input computedCipherText[4];
    signal output ciphertext[4];
    
    // Connect the signals to ecdh
    ecdh.privateKey <== myPrivateKey;
    ecdh.publicKey[0] <== reciverPublicKey[0];
    ecdh.publicKey[1] <== reciverPublicKey[1];
    computedSharedKey[0] <== ecdh.sharedKey[0];
    computedSharedKey[1] <== ecdh.sharedKey[1];
    // check if the result is same as offchain computation
    resultKey[0] === computedSharedKey[0];
    resultKey[1] === computedSharedKey[1];

    // Connect the signals to Poseidon
    poseidonEncrypt.message <== message;
    poseidonEncrypt.nonce <== nonce;
    poseidonEncrypt.key <== [resultKey[0],resultKey[1]];

    // check if the ciphertext matches
    poseidonEncrypt.ciphertext[0] === computedCipherText[0];
    poseidonEncrypt.ciphertext[1] === computedCipherText[1];
    poseidonEncrypt.ciphertext[2] === computedCipherText[2];
    poseidonEncrypt.ciphertext[3] === computedCipherText[3];

    // outputs the cypher
    ciphertext[0] <== poseidonEncrypt.ciphertext[0];
    ciphertext[1] <== poseidonEncrypt.ciphertext[1];
    ciphertext[2] <== poseidonEncrypt.ciphertext[2];
    ciphertext[3] <== poseidonEncrypt.ciphertext[3];

}
