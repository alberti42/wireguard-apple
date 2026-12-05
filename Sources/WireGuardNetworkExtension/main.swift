// SPDX-License-Identifier: MIT
// Copyright © 2018-2023 WireGuard LLC. All Rights Reserved.

// Entry point of the macOS system extension. The system starts this process
// as root; NEProvider then creates a PacketTunnelProvider for each tunnel.

import Foundation
import NetworkExtension

autoreleasepool {
    NEProvider.startSystemExtensionMode()
}

dispatchMain()
