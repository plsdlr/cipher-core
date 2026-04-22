// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.13;

/// @title BabyJubjub
/// @notice Validates points on the Baby Jubjub twisted Edwards curve
/// @dev Cosmetic on-chain guard. Real security comes from the ZK proof verifier.
library BabyJubjub {
    /// @dev BN254 scalar field prime
    uint256 constant FIELD_PRIME =
        21888242871839275222246405745257275088548364400416034343698204186575808495617;

    /// @dev Curve parameter a for the twisted Edwards equation: a*x² + y² = 1 + d*x²*y²
    uint256 constant A = 168700;

    /// @dev Curve parameter d
    uint256 constant D = 168696;

    /// @notice Returns true if (x, y) is a valid, non-identity point on Baby Jubjub
    /// @dev Checks:
    ///      1. x and y are in the BN254 scalar field (< FIELD_PRIME)
    ///      2. (x, y) satisfies a*x² + y² ≡ 1 + d*x²*y² (mod FIELD_PRIME)
    ///      3. (x, y) is not the neutral element (0, 1)
    /// @param x X-coordinate
    /// @param y Y-coordinate
    function isValidPublicKey(uint256 x, uint256 y) internal pure returns (bool) {
        // Field range check
        if (x >= FIELD_PRIME || y >= FIELD_PRIME) return false;

        // Reject the neutral element (identity point)
        if (x == 0 && y == 1) return false;

        // Curve equation: a*x² + y² ≡ 1 + d*x²*y² (mod p)
        uint256 x2 = mulmod(x, x, FIELD_PRIME);
        uint256 y2 = mulmod(y, y, FIELD_PRIME);

        uint256 lhs = addmod(mulmod(A, x2, FIELD_PRIME), y2, FIELD_PRIME);
        uint256 rhs = addmod(1, mulmod(D, mulmod(x2, y2, FIELD_PRIME), FIELD_PRIME), FIELD_PRIME);

        return lhs == rhs;
    }
}
