// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity ^0.8.13;
import {LibString} from "solady/utils/LibString.sol";
import {Base64} from "solady/utils/Base64.sol";
import {Owned} from "solmate/auth/Owned.sol";

/// @notice Metadata renderer for Cipher NFTs with zero-knowledge encrypted data
/// @dev Generates dynamic metadata and HTML for generative art based on encrypted on-chain values
/// @author plsdlr
contract renderMetadata is Owned {
    /// @notice Static SVG thumbnail used as the glowie image for NFTs
    string constant blob =
        unicode'<?xml version="1.0" encoding="UTF-8"?><svg width="300" height="300" viewBox="0 0 79.375 79.375" xmlns="http://www.w3.org/2000/svg"><defs><style>@font-face{font-family:"FreeSans";font-weight:600;src:url(data:font/ttf;base64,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AfgCHAAcACUAACU0NjU0JiMjFSMRITIWFRQHHgUXFBcVIyYTNCYjIxUzMjYBWwEhJGuEATdORFsVEhUGBwEBF4wREicocnIoJ10WGgkiHtYCHFk4YiQJCBYRLi0uHw4XIAFbKhqMHAD//wAV/+kCAAIlEAYAEfcAAAEACgAAAbwCHAAHAAABESMRIzUhFQEtjpUBsgG//kEBv11d//8ABgAAAhACHBAGABP8AP//AA8AAAMIAhwQBgAUBQAAAQAKAAAB9AIcAAgAACUVIzUDMxc3MwFKjbOUZV2UvLy8AWDa2gACAAoAAAIUAhwABwAKAAAzEzMTIycjBzczJwq6k72UIKQeOG45Ahz95G1tysH//wAoAAAAtQLnECYAJAAAEAYAF8wAAAAAAABDAyoAAwABBAIAAgASAAAAAwABBAIABAAkABIAAwABBAMAAgAOADYAAwABBAMABAAgAEQAAwABBAUAAgAKAGQAAwABBAUABAAcAG4AAwABBAYAAgAGAIoAAwABBAYABAAYAJAAAwABBAcAAgAIAKgAAwABBAcABAAaALAAAwABBAgAAgAMAMoAAwABBAgABAAgANYAAwABBAkAAACaAPYAAwABBAkAAQAQAZAAAwABBAkAAgAIAaAAAwABBAkAAwAwAagAAwABBAkABAAaAdgAAwABBAkABQAkAfIAAwABBAkABgAYAhYAAwABBAkACAAGAi4AAwABBAkACwBWAjQAAwABBAkADQmSAooAAwABBAkADgBIDBwAAwABBAoAAgAODGQAAwABBAoABAAgDHIAAwABBAsAAgASDJIAAwABBAsABAAkDKQAAwABBAwAAgAIDMgAAwABBAwABAAaDNAAAwABBA4AAgAQDOoAAwABBA4ABAAiDPoAAwABBBAAAgASDRwAAwABBBAABAAkDS4AAwABBBMAAgAGDVIAAwABBBMABAAYDVgAAwABBBQAAgAODXAAAwABBBQABAAgDX4AAwABBBUAAgAUDZ4AAwABBBUABAAmDbIAAwABBBYAAgAODdgAAwABBBYABAAgDeYAAwABBBgAAgAIDgYAAwABBBgABAAaDg4AAwABBBkAAgAUDigAAwABBBkABAAmDjwAAwABBBsAAgAKDmIAAwABBBsABAAcDmwAAwABBB0AAgAGDogAAwABBB0ABAAYDo4AAwABBB8AAgAKDqYAAwABBB8ABAAcDrAAAwABBCEAAgAWDswAAwABBCEABAAoDuIAAwABBCIAAgAMDwoAAwABBCIABAAeDxYAAwABBCQAAgAMDzQAAwABBCQABAAeD0AAAwABBCYAAgAWD14AAwABBCYABAAoD3QAAwABBCcAAgASD5wAAwABBCcABAAkD64AAwABBCoAAgAID9IAAwABBCoABAAaD9oAAwABBC0AAgAKD/QAAwABBC0ABAAcD/4AAwABBDkAAgAKEBoAAwABBDkABAAcECQEPwQ+BDsEQwRHBDUEQAQ1BD0ARgByAGUAZQBTAGEAbgBzACAEPwQ+BDsEQwRHBDUEQAQ1BD0AbgBlAGcAcgBlAHQAYQBGAHIAZQBlAFMAYQBuAHMAIABuAGUAZwByAGUAdABhAHQAdQENAG4A6QBGAHIAZQBlAFMAYQBuAHMAIAB0AHUBDQBuAOkAZgBlAGQARgByAGUAZQBTAGEAbgBzACAAZgBlAGQARgBlAHQAdABGAHIAZQBlAFMAYQBuAHMAIABGAGUAdAB0A4gDvQPEA78DvQOxAEYAcgBlAGUAIABTAGEAbgBzACADiAO9A8QDvwO9A7EAQwBvAHAAeQByAGkAZwBoAHQAIAAyADAAMAAyACwAIAAyADAAMAAzACwAIAAyADAAMAA1ACwAIAAyADAAMAA4ACwAIAAyADAAMAA5ACwAIAAyADAAMQAwACwAIAAyADAAMQAyACAARwBOAFUAIABGAHIAZQBlAGYAbwBuAHQAIABjAG8AbgB0AHIAaQBiAHUAdABvAHIAcwAuAEYAcgBlAGUAUwBhAG4AcwBCAG8AbABkAEcATgBVADoAIABGAHIAZQBlAFMAYQBuAHMAIABCAG8AbABkADoAIAAyADAAMQAyAEYAcgBlAGUAUwBhAG4AcwAgAEIAbwBsAGQAVgBlAHIAcwBpAG8AbgAgADAANAAxADIALgAyADIANgAxACAARgByAGUAZQBTAGEAbgBzAEIAbwBsAGQARwBOAFUAaAB0AHQAcABzADoALwAvAHMAYQB2AGEAbgBuAGEAaAAuAGcAbgB1AC4AbwByAGcALwBwAHIAbwBqAGUAYwB0AHMALwBmAHIAZQBlAGYAbwBuAHQALwBUAGgAaQBzACAAYwBvAG0AcAB1AHQAZQByACAAZgBvAG4AdAAgAGkAcwAgAHAAYQByAHQAIABvAGYAIABHAE4AVQAgAEYAcgBlAGUARgBvAG4AdAAuACAAIABJAHQAIABpAHMAIABmAHIAZQBlACAAcwBvAGYAdAB3AGEAcgBlADoAIAB5AG8AdQAgAGMAYQBuACAAcgBlAGQAaQBzAHQAcgBpAGIAdQB0AGUAIABpAHQAIABhAG4AZAAvAG8AcgAgAG0AbwBkAGkAZgB5ACAAaQB0ACAAdQBuAGQAZQByACAAdABoAGUAIAB0AGUAcgBtAHMAIABvAGYAIAB0AGgAZQAgAEcATgBVACAARwBlAG4AZQByAGEAbAAgAFAAdQBiAGwAaQBjACAATABpAGMAZQBuAHMAZQAgAGEAcwAgAHAAdQBiAGwAaQBzAGgAZQBkACAAYgB5ACAAdABoAGUAIABGAHIAZQBlACAAUwBvAGYAdAB3AGEAcgBlACAARgBvAHUAbgBkAGEAdABpAG8AbgAsACAAZQBpAHQAaABlAHIAIAB2AGUAcgBzAGkAbwBuACAAMwAgAG8AZgAgAHQAaABlACAATABpAGMAZQBuAHMAZQAsACAAbwByACAAKABhAHQAIAB5AG8AdQByACAAbwBwAHQAaQBvAG4AKQAgAGEAbgB5ACAAbABhAHQAZQByACAAdgBlAHIAcwBpAG8AbgAuAAoACgBUAGgAaQBzACAAZgBvAG4AdAAgAGkAcwAgAGQAaQBzAHQAcgBpAGIAdQB0AGUAZAAgAGkAbgAgAHQAaABlACAAaABvAHAAZQAgAHQAaABhAHQAIABpAHQAIAB3AGkAbABsACAAYgBlACAAdQBzAGUAZgB1AGwALAAgAGIAdQB0ACAAVwBJAFQASABPAFUAVAAgAEEATgBZACAAVwBBAFIAUgBBAE4AVABZADsAIAB3AGkAdABoAG8AdQB0ACAAZQB2AGUAbgAgAHQAaABlACAAaQBtAHAAbABpAGUAZAAgAHcAYQByAHIAYQBuAHQAeQAgAG8AZgAgAE0ARQBSAEMASABBAE4AVABBAEIASQBMAEkAVABZACAAbwByACAARgBJAFQATgBFAFMAUwAgAEYATwBSACAAQQAgAFAAQQBSAFQASQBDAFUATABBAFIAIABQAFUAUgBQAE8AUwBFAC4AIAAgAFMAZQBlACAAdABoAGUAIABHAE4AVQAgAEcAZQBuAGUAcgBhAGwAIABQAHUAYgBsAGkAYwAgAEwAaQBjAGUAbgBzAGUAIABmAG8AcgAgAG0AbwByAGUAIABkAGUAdABhAGkAbABzAC4ACgAKAFkAbwB1ACAAcwBoAG8AdQBsAGQAIABoAGEAdgBlACAAcgBlAGMAZQBpAHYAZQBkACAAYQAgAGMAbwBwAHkAIABvAGYAIAB0AGgAZQAgAEcATgBVACAARwBlAG4AZQByAGEAbAAgAFAAdQBiAGwAaQBjACAATABpAGMAZQBuAHMAZQAgAGEAbABvAG4AZwAgAHcAaQB0AGgAIAB0AGgAaQBzACAAZgBvAG4AdAAuACAAIABJAGYAIABuAG8AdAAsACAAcwBlAGUAIAAKACAAIAAgACAAaAB0AHQAcAA6AC8ALwB3AHcAdwAuAGcAbgB1AC4AbwByAGcALwBsAGkAYwBlAG4AcwBlAHMALwAKAAoAQQBzACAAYQAgAHMAcABlAGMAaQBhAGwAIABlAHgAYwBlAHAAdABpAG8AbgAsACAAaQBmACAAeQBvAHUAIABjAHIAZQBhAHQAZQAgAGEAIABkAG8AYwB1AG0AZQBuAHQAIAB3AGgAaQBjAGgAIAB1AHMAZQBzACAAdABoAGkAcwAgAGYAbwBuAHQALAAgAGEAbgBkACAAZQBtAGIAZQBkACAAdABoAGkAcwAgAGYAbwBuAHQAIABvAHIAIAB1AG4AYQBsAHQAZQByAGUAZAAgAHAAbwByAHQAaQBvAG4AcwAgAG8AZgAgAHQAaABpAHMAIABmAG8AbgB0ACAAaQBuAHQAbwAgAHQAaABlACAAZABvAGMAdQBtAGUAbgB0ACwAIAB0AGgAaQBzACAAZgBvAG4AdAAgAGQAbwBlAHMAIABuAG8AdAAgAGIAeQAgAGkAdABzAGUAbABmACAAYwBhAHUAcwBlACAAdABoAGUAIAByAGUAcwB1AGwAdABpAG4AZwAgAGQAbwBjAHUAbQBlAG4AdAAgAHQAbwAgAGIAZQAgAGMAbwB2AGUAcgBlAGQAIABiAHkAIAB0AGgAZQAgAEcATgBVACAARwBlAG4AZQByAGEAbAAgAFAAdQBiAGwAaQBjACAATABpAGMAZQBuAHMAZQAuACAAVABoAGkAcwAgAGUAeABjAGUAcAB0AGkAbwBuACAAZABvAGUAcwAgAG4AbwB0ACAAaABvAHcAZQB2AGUAcgAgAGkAbgB2AGEAbABpAGQAYQB0AGUAIABhAG4AeQAgAG8AdABoAGUAcgAgAHIAZQBhAHMAbwBuAHMAIAB3AGgAeQAgAHQAaABlACAAZABvAGMAdQBtAGUAbgB0ACAAbQBpAGcAaAB0ACAAYgBlACAAYwBvAHYAZQByAGUAZAAgAGIAeQAgAHQAaABlACAARwBOAFUAIABHAGUAbgBlAHIAYQBsACAAUAB1AGIAbABpAGMAIABMAGkAYwBlAG4AcwBlAC4AIABJAGYAIAB5AG8AdQAgAG0AbwBkAGkAZgB5ACAAdABoAGkAcwAgAGYAbwBuAHQALAAgAHkAbwB1ACAAbQBhAHkAIABlAHgAdABlAG4AZAAgAHQAaABpAHMAIABlAHgAYwBlAHAAdABpAG8AbgAgAHQAbwAgAHkAbwB1AHIAIAB2AGUAcgBzAGkAbwBuACAAbwBmACAAdABoAGUAIABmAG8AbgB0ACwAIABiAHUAdAAgAHkAbwB1ACAAYQByAGUAIABuAG8AdAAgAG8AYgBsAGkAZwBhAHQAZQBkACAAdABvACAAZABvACAAcwBvAC4AIABJAGYAIAB5AG8AdQAgAGQAbwAgAG4AbwB0ACAAdwBpAHMAaAAgAHQAbwAgAGQAbwAgAHMAbwAsACAAZABlAGwAZQB0AGUAIAB0AGgAaQBzACAAZQB4AGMAZQBwAHQAaQBvAG4AIABzAHQAYQB0AGUAbQBlAG4AdAAgAGYAcgBvAG0AIAB5AG8AdQByACAAdgBlAHIAcwBpAG8AbgAuAGgAdAB0AHAAOgAvAC8AdwB3AHcALgBnAG4AdQAuAG8AcgBnAC8AYwBvAHAAeQBsAGUAZgB0AC8AZwBwAGwALgBoAHQAbQBsAE4AZQBnAHIAaQB0AGEARgByAGUAZQBTAGEAbgBzACAATgBlAGcAcgBpAHQAYQBMAGkAaABhAHYAbwBpAHQAdQBGAHIAZQBlAFMAYQBuAHMAIABMAGkAaABhAHYAbwBpAHQAdQBHAHIAYQBzAEYAcgBlAGUAUwBhAG4AcwAgAEcAcgBhAHMARgDpAGwAawD2AHYA6QByAEYAcgBlAGUAUwBhAG4AcwAgAEYA6QBsAGsA9gB2AOkAcgBHAHIAYQBzAHMAZQB0AHQAbwBGAHIAZQBlAFMAYQBuAHMAIABHAHIAYQBzAHMAZQB0AHQAbwBWAGUAdABGAHIAZQBlAFMAYQBuAHMAIABWAGUAdABIAGEAbAB2AGYAZQB0AEYAcgBlAGUAUwBhAG4AcwAgAEgAYQBsAHYAZgBlAHQAUABvAGcAcgB1AGIAaQBvAG4AeQBGAHIAZQBlAFMAYQBuAHMAIABQAG8AZwByAHUAYgBpAG8AbgB5AE4AZQBnAHIAaQB0AG8ARgByAGUAZQBTAGEAbgBzACAATgBlAGcAcgBpAHQAbwBnAHIAbwBzAEYAcgBlAGUAUwBhAG4AcwAgAGcAcgBvAHMEHwQ+BDsEQwQ2BDgEQAQ9BEsEOQBGAHIAZQBlAFMAYQBuAHMAIAQfBD4EOwRDBDYEOARABD0ESwQ5AFQAdQENAG4A6QBGAHIAZQBlAFMAYQBuAHMAIABUAHUBDQBuAOkARgBlAHQARgByAGUAZQBTAGEAbgBzACAARgBlAHQASwBhAGwBMQBuAEYAcgBlAGUAUwBhAG4AcwAgAEsAYQBsATEAbgBoAHUAcgB1AGYAIAB0AGUAYgBhAGwARgByAGUAZQBTAGEAbgBzACAAaAB1AHIAdQBmACAAdABlAGIAYQBsBDYEOARABD0EOAQ5AEYAcgBlAGUAUwBhAG4AcwAgBDYEOARABD0EOAQ5AEsAcgBlAHAAawBvAEYAcgBlAGUAUwBhAG4AcwAgAEsAcgBlAHAAawBvAHQAcgBlAGsAbgByAGEAawBzAHQAcwBGAHIAZQBlAFMAYQBuAHMAIAB0AHIAZQBrAG4AcgBhAGsAcwB0AHMAcAB1AHMAagB1AG8AZABpAHMARgByAGUAZQBTAGEAbgBzACAAcAB1AHMAagB1AG8AZABpAHMBEQDiAyMAbQBGAHIAZQBlAFMAYQBuAHMAIAERAOIDIwBtAEwAbwBkAGkAYQBGAHIAZQBlAFMAYQBuAHMAIABMAG8AZABpAGEJJwlDCTcJTQkfAEYAcgBlAGUAUwBhAG4AcwAgCScJQwk3CU0JHwAAAAMAAAAAAAD/iABFAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQADAAkADgAWAA3//wAPAAAAAQAAAADcJ2uCAAAAAMPeWe8AAAAAy8XbXQABAAAADAAAAAAAAAACAAQAAQAVAAEAFgAWAAIAGAAcAAIAHQAxAAEAAQAAAAoAHAAeAAFERkxUAAgABAAAAAD//wAAAAAAAAABAAAACgCGALgAC0RGTFQARGFybW4ATmN5cmwATmRldjIATmRldmEATmdlb3IATmdyZWsATmd1cjIATmd1cnUATmhlYnIATmxhdG4AUgAEAAAAAP//AAAAAAAAABAAAlRSSyAAGm5sICAAIgAA//8AAgAAAAIAAP//AAEAAwAA//8AAQABAARsaWdhABpsaWdhACBzbWNwACZzbWNwACwAAAABAAIAAAABAAMAAAABAAEAAAABAAAABAAKABgAWACcAAEAAAABAAgAAQCkACcAAQAAAAEACAACAC4AFAAwAB0AHgAfACAAIQAiACMAJAAlACYAJwAoACkAKgArACwALQAuAC8AAgABAAIAFQAAAAQAAAABAAgAAQA2AAEACAAFAAwAFAAcACIAKAAcAAMABwANABsAAwAHAAoAGgACAA0AGQACAAoAGAACAAcAAQABAAcABAAAAAEACAABABIAAQAIAAEABAAWAAIACwABAAEACg==) format("truetype");}</style><path id="a" d="M 39.9875,17.3875 A 22.3,22.3 0 1,1 39.987,17.3875"/></defs><rect fill="white" width="79.375" height="79.375"/><g><path fill="#000" d="m 68.2,33.31 v 3.42 c 0,0 0,0 0.01,0 1.56,0 3.03,1.28 3.03,2.87 0,1.58 -1.47,2.87 -3.03,2.87 0,0 0,0 -0.01,0 v 3.42 c 0,0 0,0 0.01,0 3.49,0 6.53,-2.82 6.53,-6.3 0,-3.47 -3.04,-6.29 -6.53,-6.29 0,0 0,0 -0.01,0 z"/><g transform="translate(-0.33,0.02)"><path fill="#000004" d="m 40.17,10.53 c -16.08,0 -29.13,13.05 -29.13,29.13 0,16.08 13.05,29.13 29.13,29.13 14.65,0 26.78,-10.83 28.83,-24.92 h -2.28 C 64.69,56.71 53.57,66.54 40.17,66.54 c -14.84,0 -26.88,-12.04 -26.88,-26.88 0,-14.84 12.04,-26.88 26.88,-26.88 13.36,0 24.44,9.76 26.52,22.53 h 2.28 C 66.87,21.3 54.77,10.53 40.17,10.53 Z"/><text font-family="FreeSans" font-size="4.4" font-weight="600"><animateTransform attributeName="transform" type="rotate" values="0 39.9875 39.6875;360 39.9875 39.6875" dur="8s" repeatCount="indefinite"/><textPath href="#a">the object of knowledge by revelation is nothing than obedience</textPath></text><rect fill="white" x="50" y="34" width="18" height="10"/><rect fill="#000" width="46.73" height="3.43" x="22.13" y="33.28"/><rect fill="#000" width="11.58" height="3.42" x="57.27" y="42.45"/><path fill="#000" d="m 47.76,37.7 c -2.06,0 -3.73,1.67 -3.73,3.73 0,0 0,0 0,0.01 0.71,-1.17 2.1,-1.97 3.71,-1.97 1.63,0 3.05,0.83 3.74,2.04 0,-0.03 0,-0.05 0,-0.08 0,-2.06 -1.67,-3.73 -3.73,-3.73 z"/><path fill="#000" d="m 25.25,42.45 c 1.1,6.79 7.24,12 14.65,12 7.41,0 13.55,-5.21 14.65,-12 z m 4.72,3.3 h 19.85 c -1.91,3.23 -5.63,5.44 -9.92,5.44 -4.29,0 -8.02,-2.2 -9.92,-5.44 z"/><path fill="#000004" d="m 39.97,18.52 c -10.64,0 -19.44,7.92 -20.82,18.19 h 3.54 c 1.35,-8.32 8.58,-14.69 17.28,-14.69 8.7,0 15.93,6.36 17.28,14.69 h 3.53 C 59.4,26.44 50.61,18.52 39.97,18.52 Z M 18.97,38.64 c -0.01,0.3 -0.02,0.59 -0.02,0.89 0,11.6 9.41,21.01 21.01,21.01 10.61,0 19.39,-7.88 20.81,-18.1 h -3.54 c -1.39,8.28 -8.59,14.6 -17.27,14.6 -9.67,0 -17.51,-7.85 -17.51,-17.51 0,-0.3 0.01,-0.6 0.02,-0.89 z"/><path fill="#000" d="m 39.04,17.79 -0.41,0.88 2.87,0 -0.42,-0.87 z"/><text transform="matrix(0.15451728,0,0,0.15451728,56.407185,35.001987)" font-size="45" fill="#000"><tspan x="-170.8457" y="47.162109">⚈</tspan></text></g></g></svg>';

    /// @dev These parts are interpolated with the encrypted data to create the generative artwork
    bytes[4] public htmlHexStrings;

    constructor() Owned(msg.sender) {}

    /// @dev Only callable by owner, sets all 4 parts of the HTML template at once
    /// @param _htmlHexStrings Array of 4 bytes arrays containing the HTML template parts
    function setHexStrings(bytes[4] memory _htmlHexStrings) external onlyOwner {
        htmlHexStrings = _htmlHexStrings;
    }

    /*----------------------------------------------*/
    /*                    WARNING                   */
    /*----------------------------------------------*/

    // getHTML and getHTMLBase64 both might reveal your cipher seed to the rpc provider (if you are using one).
    // to stay private call these function with 0 values and edit the html manually

    /// @notice Generates the complete HTML by interpolating encoded values into the HTML template
    /// @dev Concatenates the 4 HTML parts with the 3 encoded values to create interactive generative art
    /// @dev WARNING: Calling with real values may reveal cipher seed to RPC provider
    /// @param encodedValues Array of 3 uint256 values representing encrypted data slots
    /// @return Complete HTML string with encoded values embedded
    function getHTML(
        uint[3] memory encodedValues
    ) public view returns (string memory) {
        return
            string.concat(
                string(htmlHexStrings[0]),
                LibString.toString(encodedValues[0]),
                string(htmlHexStrings[1]),
                LibString.toString(encodedValues[1]),
                string(htmlHexStrings[2]),
                LibString.toString(encodedValues[2]),
                string(htmlHexStrings[3])
            );
    }

    /// @notice Returns base64 encoded HTML as a data URI
    /// @dev Encodes the HTML output from getHTML() into a base64 data URI
    /// @dev WARNING: Calling with real values may reveal cipher seed to RPC provider
    /// @param encodedValues Array of 3 uint256 values representing encrypted data slots
    /// @return Base64 encoded data URI string
    function getHTMLBase64(
        uint[3] memory encodedValues
    ) public view returns (string memory) {
        return
            string.concat(
                "data:text/html;base64,",
                Base64.encode(bytes(getHTML(encodedValues)), false, false)
            );
    }

    /// @notice Generates the collection-level metadata JSON
    /// @dev Creates metadata describing the entire Cipher collection with edition size and materials
    /// @param editionSize Total number of NFTs in the collection
    /// @return JSON string with collection metadata
    function renderCollectionMetadata(
        uint editionSize
    ) internal view returns (string memory) {
        return
            string.concat(
                '{"description": "Ciphers is a blockchain and zero knowledge based generative work which contains secret data stored onchain verifiable encrypted through zero knowledge proofs. The artwork can only be decrypted by the owner.","name": "Cipher","editionSize": "',
                LibString.toString(editionSize),
                '","material": "custom zero knowledge circuit, smart contract, javascript, circom",',
                '"javascript-code":"data:text/html;base64,',
                getHTMLBase64([uint256(0), uint256(0), uint256(0)]),
                '","encrypted-svg-thumbnail":"',
                encodedSVG(),
                '"}'
            );
    }

    /// @notice Returns base64 encoded collection metadata as a data URI
    /// @dev Encodes the collection metadata JSON into a base64 data URI for contract-level metadata
    /// @param editionSize Total number of NFTs in the collection
    /// @return Base64 encoded data URI string containing collection metadata
    function collectionMetadata(
        uint editionSize
    ) external view returns (string memory) {
        return
            string.concat(
                "data:application/json;base64,",
                Base64.encode(
                    bytes(renderCollectionMetadata(editionSize)),
                    false,
                    false
                )
            );
    }

    /// @notice Returns base64 encoded token metadata as a data URI
    /// @dev This is the main function called by tokenURI() in the ERC721 contract
    /// @param n Token ID
    /// @param field1 First encrypted data slot
    /// @param field2 Second encrypted data slot
    /// @param field3 Third encrypted data slot
    /// @param field4 Fourth encrypted data slot
    /// @return Base64 encoded data URI string containing token metadata
    function renderGlowieMetadata(
        uint256 n,
        uint256 field1,
        uint256 field2,
        uint256 field3,
        uint256 field4
    ) public view returns (string memory) {
        return
            string.concat(
                "data:application/json;base64,",
                Base64.encode(
                    bytes(
                        generateGlowieMetadata(
                            n,
                            field1,
                            field2,
                            field3,
                            field4
                        )
                    ),
                    false,
                    false
                )
            );
    }

    /// @notice Generates the glowie token-level metadata JSON
    /// @dev Creates glowie metadata for a specific token including encrypted data slots as attributes
    /// @param n Token ID
    /// @param field1 First encrypted data slot
    /// @param field2 Second encrypted data slot
    /// @param field3 Third encrypted data slot
    /// @param field4 Fourth encrypted data slot
    /// @return JSON string with token metadata
    function generateGlowieMetadata(
        uint256 n,
        uint256 field1,
        uint256 field2,
        uint256 field3,
        uint256 field4
    ) internal view returns (string memory) {
        return
            string.concat(
                '{"description": "Ciphers is a blockchain and zero knowledge based generative work which contains secret data stored onchain verifiable encrypted through zero knowledge proofs. The artwork can only be decrypted by the owner.",',
                '"name": "Cipher ',
                LibString.toString(n),
                '","attributes":',
                buildAttributes(field1, field2, field3, field4),
                ',"image":"',
                encodedSVG(),
                '"}'
            );
    }

    /// @notice Builds the attributes array for glowie token metadata
    /// @dev Constructs a JSON array of 4 encrypted data slot attributes
    /// @param field1 First encrypted data slot value
    /// @param field2 Second encrypted data slot value
    /// @param field3 Third encrypted data slot value
    /// @param field4 Fourth encrypted data slot value
    /// @return JSON array string with attribute objects
    function buildAttributes(
        uint256 field1,
        uint256 field2,
        uint256 field3,
        uint256 field4
    ) internal pure returns (string memory) {
        return
            string.concat(
                '[{"Encrypted Dataslot 1":"',
                LibString.toString(field1),
                '"},{"Encrypted Dataslot 2":"',
                LibString.toString(field2),
                '"},{"Encrypted Dataslot 3":"',
                LibString.toString(field3),
                '"},{"Encrypted Dataslot 4":"',
                LibString.toString(field4),
                '"}]'
            );
    }

    /// @notice Encodes the static SVG thumbnail as a base64 data URI
    /// @dev Returns the cipher icon as a data URI for use in metadata
    /// @return Base64 encoded SVG data URI string
    function encodedSVG() internal view returns (string memory) {
        return
            string.concat(
                "data:image/svg+xml;base64,",
                Base64.encode(bytes(blob), false, false)
            );
    }
}
