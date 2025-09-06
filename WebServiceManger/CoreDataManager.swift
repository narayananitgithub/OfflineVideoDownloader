//
//  CoreDataManager.swift
//  OfflineVideoDownloader
//
//  Created by Narayanasamy on 05/09/25.
//

import CoreData
import Foundation

final class CoreDataManager {
    static let shared = CoreDataManager()
    private var cleanupTimer: Timer?
    
    private init() {
        setupCleanupTimer()
    }

    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "OfflineVideoDownloader")
        container.loadPersistentStores { _, error in
            if let error = error {
                fatalError("CoreData failed: \(error)")
            }
        }
        return container
    }()

    var context: NSManagedObjectContext {
        return persistentContainer.viewContext
    }

    func saveContext() {
        if context.hasChanges {
            try? context.save()
        }
    }

    func createVideo(title: String, url: String) -> DownloadedVideo {
        let video = DownloadedVideo(context: context)
        video.id = UUID().uuidString
        video.title = title
        video.url = url
        video.downloadDate = Date()
        video.expiryDate = Calendar.current.date(byAdding: .day, value: 30, to: Date())
        video.downloadStatus = "queued"
        video.downloadProgress = 0.0
        video.fileSize = 0
        video.retryCount = 0
        saveContext()
        return video
    }

    func fetchDownloadedVideos() -> [DownloadedVideo] {
        let request: NSFetchRequest<DownloadedVideo> = DownloadedVideo.fetchRequest()
        return (try? context.fetch(request)) ?? []
    }

    func deleteVideo(_ video: DownloadedVideo) {
        if let localPath = video.localPath, FileManager.default.fileExists(atPath: localPath) {
            try? FileManager.default.removeItem(atPath: localPath)
        }
        context.delete(video)
        saveContext()
    }

    func cleanupExpiredVideos() {
        let videos = fetchDownloadedVideos()
        var expiredCount = 0
        for video in videos {
            if let expiry = video.expiryDate, Date() > expiry {
                deleteVideo(video)
                expiredCount += 1
            }
        }
        
        if expiredCount > 0 {
            print("Cleaned up \(expiredCount) expired videos")
        }
    }
    
    private func setupCleanupTimer() {
        // Run cleanup every hour
        cleanupTimer = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { _ in
            self.cleanupExpiredVideos()
        }
    }
    
    deinit {
        cleanupTimer?.invalidate()
    }
}
