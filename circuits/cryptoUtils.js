
const { Point, mulPointEscalar } = require("@zk-kit/baby-jubjub");
const { crypto } = require("@zk-kit/utils");
const { derivePublicKey,
    deriveSecretScalar } = require("@zk-kit/eddsa-poseidon");
const fs = require('node:fs');

/**
 * Utility functions for cryptographic operations and file handling
 */

/**
 * Generates a key pair consisting of private and public keys
 * @returns {Array} An array containing [privateKey, publicKey]
 */
function keyGeneration() {
    const privKey = crypto.getRandomValues(32);
    const publicKey = derivePublicKey(privKey);
    return [privKey, publicKey];
}

/**
 * Generates an encryption key from a key pair
 * @param {Array} keyPair - Array containing [privateKey, publicKey]
 * @returns {Object} The generated encryption key
 */
function generateEncryptionKey(keyPair) {
    const secretScalar = deriveSecretScalar(keyPair[0]);
    return mulPointEscalar(keyPair[1], secretScalar);
}

/**
 * Generates an ECDH shared key from a private key and a public key
 * @param {Buffer} privKey - The private key
 * @param {Object} pubKey - The public key
 * @returns {Object} The generated ECDH shared key
 */
function genEcdhSharedKey(privKey, pubKey) {
    const secretScalar = deriveSecretScalar(privKey);
    return mulPointEscalar(pubKey, secretScalar);
}

/**
 * Reads and parses a JSON file from the specified path
 * @param {string} path - Path to the JSON file
 * @returns {Object|null} Parsed JSON object or null if an error occurs
 */
function readJsonFromPath(path) {
    try {
        const data = fs.readFileSync(path, 'utf8');
        return JSON.parse(data);
    } catch (error) {
        console.error("Error reading or parsing file:", error.message);
        return null;
    }
}

module.exports = {
    keyGeneration,
    generateEncryptionKey,
    genEcdhSharedKey,
    readJsonFromPath
};
