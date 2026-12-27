/*
 * Copyright 2026, gRPC Authors All rights reserved.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

#if os(Linux)
#if canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif
#endif

/// Whether a vsock connection can actually be established locally.
///
/// The vsock address family existing is enough to bind a listener, but connecting to
/// `VMADDR_CID_LOCAL` additionally needs the `vsock_loopback` transport (Linux 5.6+), so tests which
/// establish a connection need this stricter check. The transport can be either a loaded module or
/// built into the kernel; both appear under `/sys/module`, whereas `/proc/modules` lists only the
/// former.
func vsockLoopbackAvailable() -> Bool {
  #if os(Linux)
  guard FileManager.default.fileExists(atPath: "/sys/module/vsock_loopback") else {
    return false
  }

  // Containers can see the host module while seccomp denies AF_VSOCK.
  #if canImport(Glibc)
  let socketType = CInt(SOCK_STREAM.rawValue)
  #else
  let socketType = SOCK_STREAM
  #endif
  let descriptor = socket(AF_VSOCK, socketType, 0)
  if descriptor == -1 {
    // Let the real RPC surface unexpected failures such as descriptor exhaustion.
    return errno != EPERM && errno != EACCES && errno != EAFNOSUPPORT
  }
  _ = close(descriptor)
  return true
  #else
  return false
  #endif
}
