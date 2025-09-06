//
//  BackgroundDownloadManager.swift
//  OfflineVideoDownloader
//
//  Created by Narayanasamy on 05/09/25.
//

import Foundation
import UserNotifications
import CoreData

class BackgroundDownloadManager: NSObject {
    static let shared = BackgroundDownloadManager()
    
    private var backgroundSession: URLSession!
    private let sessionIdentifier = "com.narayanan.OfflineVideoDownloader.backroundsession"
    private var activeDownloads: [String: DownloadedVideo] = [:]
    private var downloadQueue: [DownloadedVideo] = []
    private let maxConcurrentDownloads = 3
    var backgroundCompletionHandler: (() -> Void)?
    
    override init() {
        super.init()
        setupBackgroundSession()
    }
    
    private func setupBackgroundSession() {
        let config = URLSessionConfiguration.background(withIdentifier: sessionIdentifier)
        config.isDiscretionary = false
        config.sessionSendsLaunchEvents = true
        backgroundSession = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        restoreOngoingDownloads()
    }

    private func restoreOngoingDownloads() {
        backgroundSession.getAllTasks { tasks in
            let videos = CoreDataManager.shared.fetchDownloadedVideos()
            var idToVideo: [String: DownloadedVideo] = [:]
            for video in videos {
                if let id = video.id {
                    idToVideo[id] = video
                }
            }
            for task in tasks {
                if let id = task.taskDescription, let video = idToVideo[id] {
                    self.activeDownloads[id] = video
                    if task.state == .running {
                        video.downloadStatus = "downloading"
                    } else if task.state == .suspended {
                        video.downloadStatus = "paused"
                    }
                }
            }
            CoreDataManager.shared.saveContext()
        }
    }
    
    func startDownload(for video: DownloadedVideo) -> Bool {
        guard let url = URL(string: video.url ?? "") else { return false }
        
        // Check if already downloading
        if activeDownloads[video.id ?? ""] != nil {
            return true
        }
        
        // Check available storage with better estimation
        if !hasEnoughStorage(for: url) {
            NotificationCenter.default.post(name: .downloadFailed, object: video, userInfo: ["error": "Insufficient storage space"])
            return false
        }
        
        // If at max concurrent downloads, add to queue
        if activeDownloads.count >= maxConcurrentDownloads {
            video.downloadStatus = "queued"
            downloadQueue.append(video)
            CoreDataManager.shared.saveContext()
            return true
        }
        
        return startActualDownload(for: video)
    }
    
    private func startActualDownload(for video: DownloadedVideo) -> Bool {
        guard let url = URL(string: video.url ?? "") else { return false }
        
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 60)
        let task = backgroundSession.downloadTask(with: request)
        task.taskDescription = video.id
        activeDownloads[video.id ?? ""] = video
        
        video.downloadStatus = "downloading"
        video.downloadProgress = 0.0
        video.downloadDate = Date()
        CoreDataManager.shared.saveContext()
        
        task.resume()
        return true
    }
    
    private func processQueue() {
        while activeDownloads.count < maxConcurrentDownloads && !downloadQueue.isEmpty {
            let video = downloadQueue.removeFirst()
            _ = startActualDownload(for: video)
        }
    }
    
    func pauseDownload(for videoId: String) {
        backgroundSession.getAllTasks { tasks in
            for task in tasks {
                if task.taskDescription == videoId {
                    task.suspend()
                    if let video = self.activeDownloads[videoId] {
                        video.downloadStatus = "paused"
                        CoreDataManager.shared.saveContext()
                    }
                    break
                }
            }
        }
    }
    
    func resumeDownload(for videoId: String) {
        backgroundSession.getAllTasks { tasks in
            for task in tasks {
                if task.taskDescription == videoId {
                    task.resume()
                    if let video = self.activeDownloads[videoId] {
                        video.downloadStatus = "downloading"
                        CoreDataManager.shared.saveContext()
                    }
                    break
                }
            }
        }
    }
    
    func retryDownload(for video: DownloadedVideo) {
        // Check retry limit (max 3 retries)
        if video.retryCount >= 3 {
            video.downloadStatus = "failed"
            CoreDataManager.shared.saveContext()
            NotificationCenter.default.post(name: .downloadFailed, object: video, userInfo: ["error": "Maximum retry attempts reached"])
            return
        }
        
        video.retryCount += 1
        video.downloadStatus = "queued"
        CoreDataManager.shared.saveContext()
        
        _ = startDownload(for: video)
    }
    
    private func hasEnoughStorage(for url: URL) -> Bool {
        // Try to get actual file size with HEAD request
        let estimatedSize = getEstimatedFileSize(for: url)
        
        do {
            let availableBytes = try FileManager.default.availableDiskSpace()
            let requiredBytes = estimatedSize + (100 * 1024 * 1024) // Keep 100MB buffer
            return availableBytes > requiredBytes
        } catch {
            return false
        }
    }
    
    private func getEstimatedFileSize(for url: URL) -> Int64 {
        // Try to get actual file size with HEAD request
        let semaphore = DispatchSemaphore(value: 0)
        var fileSize: Int64 = 100 * 1024 * 1024 // Default 100MB
        
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.timeoutInterval = 10
        
        let task = URLSession.shared.dataTask(with: request) { _, response, _ in
            if let httpResponse = response as? HTTPURLResponse,
               let contentLength = httpResponse.allHeaderFields["Content-Length"] as? String,
               let size = Int64(contentLength) {
                fileSize = size
            }
            semaphore.signal()
        }
        
        task.resume()
        _ = semaphore.wait(timeout: .now() + 10)
        
        return fileSize
    }
}

// MARK: - Step 3: URLSession Delegate Implementation

extension BackgroundDownloadManager: URLSessionDownloadDelegate {
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let videoId = downloadTask.taskDescription,
              let video = activeDownloads[videoId] else { return }
        
        // Move file to app's documents directory
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        // Try to infer filename from response if available, else fallback to id.mp4
        var filename = "\(videoId).mp4"
        if let response = downloadTask.response as? HTTPURLResponse,
           let disposition = response.allHeaderFields["Content-Disposition"] as? String,
           let name = disposition.split(separator: ";").compactMap({ part -> String? in
               let s = part.trimmingCharacters(in: .whitespaces)
               if s.lowercased().hasPrefix("filename=") { return String(s.dropFirst("filename=".count)).replacingOccurrences(of: "\"", with: "") }
               return nil
           }).first {
            filename = name
        }
        let destinationURL = documentsPath.appendingPathComponent(filename)
        
        do {
            if FileManager.default.fileExists(atPath: destinationURL.path) {
                try FileManager.default.removeItem(at: destinationURL)
            }
            try FileManager.default.moveItem(at: location, to: destinationURL)
            
            video.localPath = destinationURL.path
            video.downloadStatus = "completed"
            video.downloadProgress = 1.0
            video.fileSize = try FileManager.default.sizeOfFile(at: destinationURL)
            
            CoreDataManager.shared.saveContext()
            
            // Send completion notification
            scheduleDownloadCompleteNotification(for: video)
            scheduleExpiryNotification(for: video)
            
            NotificationCenter.default.post(name: .downloadCompleted, object: video)
            
        } catch {
            video.downloadStatus = "failed"
            CoreDataManager.shared.saveContext()
            NotificationCenter.default.post(name: .downloadFailed, object: video, userInfo: ["error": error.localizedDescription])
        }
        
        activeDownloads.removeValue(forKey: videoId)
        
        // Process next item in queue
        DispatchQueue.main.async {
            self.processQueue()
        }
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let videoId = downloadTask.taskDescription,
              let video = activeDownloads[videoId] else { return }
        
        let progress = Float(totalBytesWritten) / Float(totalBytesExpectedToWrite)
        video.downloadProgress = progress
        
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .downloadProgressUpdated, object: video)
        }
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let videoId = task.taskDescription,
              let video = activeDownloads[videoId] else { return }
        
        if let error = error {
            // Check if it's a network error that can be retried
            if isRetryableError(error) && video.retryCount < 3 {
                video.retryCount += 1
                video.downloadStatus = "queued"
                CoreDataManager.shared.saveContext()
                
                // Add back to queue for retry
                downloadQueue.append(video)
                processQueue()
            } else {
                video.downloadStatus = "failed"
                CoreDataManager.shared.saveContext()
                NotificationCenter.default.post(name: .downloadFailed, object: video, userInfo: ["error": error.localizedDescription])
            }
        }
        
        activeDownloads.removeValue(forKey: videoId)
    }
    
    private func isRetryableError(_ error: Error) -> Bool {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .networkConnectionLost, .notConnectedToInternet, .timedOut, .cannotConnectToHost:
                return true
            default:
                return false
            }
        }
        return false
    }
    
    private func scheduleDownloadCompleteNotification(for video: DownloadedVideo) {
        let content = UNMutableNotificationContent()
        content.title = "Download Complete"
        content.body = "\(video.title ?? "Video") is ready to watch offline"
        content.sound = .default
        content.badge = 1
        
        let request = UNNotificationRequest(identifier: "download-\(video.id ?? "")", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
    
    private func scheduleExpiryNotification(for video: DownloadedVideo) {
        guard let expiryDate = video.expiryDate else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "Video Expiring Soon"
        content.body = "\(video.title ?? "Video") will expire in 3 days"
        content.sound = .default
        
        // Schedule notification 3 days before expiry
        let triggerDate = Calendar.current.date(byAdding: .day, value: -3, to: expiryDate) ?? expiryDate
        let trigger = UNCalendarNotificationTrigger(dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate), repeats: false)
        
        let request = UNNotificationRequest(identifier: "expiry-\(video.id ?? "")", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}

extension BackgroundDownloadManager: URLSessionDelegate {
    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        DispatchQueue.main.async {
            self.backgroundCompletionHandler?()
            self.backgroundCompletionHandler = nil
        }
    }
}
