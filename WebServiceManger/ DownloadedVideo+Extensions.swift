//
//   DownloadedVideo+Extensions.swift.swift
//  OfflineVideoDownloader
//
//  Created by Narayanasamy on 05/09/25.
//

import Foundation
import CoreData

extension DownloadedVideo {
    /// true when expiryDate exists and is in the past
    var isExpired: Bool {
        guard let expiry = expiryDate else { return false }
        return Date() > expiry
    }

    /// Number of full days remaining until expiry (0 if expired or unknown)
    var remainingDays: Int {
        guard let expiry = expiryDate else { return 0 }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: expiry).day ?? 0
        return max(0, days)
    }
}
