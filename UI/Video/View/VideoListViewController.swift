//
//  VideoListViewController.swift
//  OfflineVideoDownloader
//
//  Created by Narayanasamy on 05/09/25.
//

import UIKit
import CoreData
import Foundation
import AVFoundation
import AVKit
import UserNotifications

class VideoListViewController: UIViewController {
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var addButton: UIBarButtonItem!
    
    private var videos: [DownloadedVideo] = []
    private var downloadingVideos: [DownloadedVideo] = []
    private var completedVideos: [DownloadedVideo] = []
    private var failedVideos: [DownloadedVideo] = []
    
    private let sections = ["Downloading", "Completed", "Failed"]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupNotifications()
        loadVideos()
        requestNotificationPermission()
        
        // Cleanup expired videos on app launch
        CoreDataManager.shared.cleanupExpiredVideos()
    }
    
    private func setupUI() {
        title = "Downloaded Videos"
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(VideoTableViewCell.self, forCellReuseIdentifier: "VideoCell")
    }
    
    private func setupNotifications() {
        NotificationCenter.default.addObserver(self, selector: #selector(downloadCompleted(_:)), name: .downloadCompleted, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(downloadFailed(_:)), name: .downloadFailed, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(downloadProgressUpdated(_:)), name: .downloadProgressUpdated, object: nil)
    }
    
    private func loadVideos() {
        videos = CoreDataManager.shared.fetchDownloadedVideos()
        categorizeVideos()
        tableView.reloadData()
    }
    
    private func categorizeVideos() {
        downloadingVideos = videos.filter { $0.downloadStatus == "downloading" || $0.downloadStatus == "paused" }
        completedVideos = videos.filter { $0.downloadStatus == "completed" }
        failedVideos = videos.filter { $0.downloadStatus == "failed" }
    }
    
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }
    
    @IBAction func addVideoTapped(_ sender: UIBarButtonItem) {
        showAddVideoAlert()
    }
    
    private func showAddVideoAlert() {
        let alert = UIAlertController(title: "Add Video", message: "Enter video URL and title", preferredStyle: .alert)
        
        alert.addTextField { textField in
            textField.placeholder = "Video URL"
            textField.text = "https://test-videos.co.uk/bigbuckbunny/mp4-h264"
        }
        
        alert.addTextField { textField in
            textField.placeholder = "Title"
        }
        
        let downloadAction = UIAlertAction(title: "Download", style: .default) { _ in
            guard let urlText = alert.textFields?[0].text, !urlText.isEmpty,
                  let title = alert.textFields?[1].text, !title.isEmpty,
                  URL(string: urlText) != nil else {
                self.showErrorAlert("Please enter valid URL and title")
                return
            }
            
            let video = CoreDataManager.shared.createVideo(title: title, url: urlText)
            
            if BackgroundDownloadManager.shared.startDownload(for: video) {
                self.loadVideos()
            } else {
                self.showErrorAlert("Failed to start download. Check storage space.")
            }
        }
        
        alert.addAction(downloadAction)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func showErrorAlert(_ message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    @objc private func downloadCompleted(_ notification: Notification) {
        DispatchQueue.main.async {
            self.loadVideos()
        }
    }
    
    @objc private func downloadFailed(_ notification: Notification) {
        DispatchQueue.main.async {
            self.loadVideos()
            if let error = notification.userInfo?["error"] as? String {
                self.showErrorAlert("Download failed: \(error)")
            }
        }
    }
    
    @objc private func downloadProgressUpdated(_ notification: Notification) {
        DispatchQueue.main.async {
            self.tableView.reloadData()
        }
    }
}

// MARK: - Table View Implementation

extension VideoListViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int {
        return sections.count
    }
    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        let sectionTitle = sections[section]
        let count: Int
        
        switch section {
        case 0: count = downloadingVideos.count
        case 1: count = completedVideos.count
        case 2: count = failedVideos.count
        default: count = 0
        }
        
        return count > 0 ? "\(sectionTitle) (\(count))" : nil
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: return downloadingVideos.count
        case 1: return completedVideos.count
        case 2: return failedVideos.count
        default: return 0
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "VideoCell", for: indexPath) as! VideoTableViewCell
        let video = getVideoForIndexPath(indexPath)
        cell.configure(with: video)
        cell.delegate = self
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let video = getVideoForIndexPath(indexPath)
        
        if video.downloadStatus == "completed" && !isVideoExpired(video) {
            playVideo(video)
        }
    }
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let video = getVideoForIndexPath(indexPath)
            CoreDataManager.shared.deleteVideo(video)
            loadVideos()
        }
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        let count: Int
        switch section {
        case 0: count = downloadingVideos.count
        case 1: count = completedVideos.count
        case 2: count = failedVideos.count
        default: count = 0
        }
        return count > 0 ? 30 : 0
    }
    
    private func getVideoForIndexPath(_ indexPath: IndexPath) -> DownloadedVideo {
        switch indexPath.section {
        case 0: return downloadingVideos[indexPath.row]
        case 1: return completedVideos[indexPath.row]
        case 2: return failedVideos[indexPath.row]
        default: return videos[indexPath.row]
        }
    }
    
    private func isVideoExpired(_ video: DownloadedVideo) -> Bool {
        guard let expiry = video.expiryDate else { return false }
        return Date() > expiry
    }
    
    private func playVideo(_ video: DownloadedVideo) {
        guard let localPath = video.localPath else {
            showErrorAlert("Video file path not found")
            return
        }
        
        // Check if file exists
        if !FileManager.default.fileExists(atPath: localPath) {
            showErrorAlert("Video file not found at: \(localPath)")
            return
        }
        
        let url = URL(fileURLWithPath: localPath)
        let player = AVPlayer(url: url)
        let playerViewController = AVPlayerViewController()
        playerViewController.player = player
        
        // Add observer for playback errors
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { _ in
            self.showErrorAlert("Failed to play video. The file may be corrupted or in an unsupported format.")
        }
        
        present(playerViewController, animated: true) {
            player.play()
        }
    }
}

extension VideoListViewController: VideoTableViewCellDelegate {
    func didTapPlay(for video: DownloadedVideo) {
        playVideo(video)
    }
    
    func didTapPauseResume(for video: DownloadedVideo) {
        if video.downloadStatus == "downloading" {
            BackgroundDownloadManager.shared.pauseDownload(for: video.id!)
        } else if video.downloadStatus == "paused" {
            BackgroundDownloadManager.shared.resumeDownload(for: video.id!)
        }
    }
    
    func didTapRetry(for video: DownloadedVideo) {
        BackgroundDownloadManager.shared.retryDownload(for: video)
        loadVideos()
    }
}

extension FileManager {
    func availableDiskSpace() throws -> Int64 {
        let attributes = try attributesOfFileSystem(forPath: urls(for: .documentDirectory, in: .userDomainMask)[0].path)
        return attributes[.systemFreeSize] as? Int64 ?? 0
    }
    
    func sizeOfFile(at url: URL) throws -> Int64 {
        let attributes = try attributesOfItem(atPath: url.path)
        return attributes[.size] as? Int64 ?? 0
    }
}

extension Notification.Name {
    static let downloadCompleted = Notification.Name("downloadCompleted")
    static let downloadFailed = Notification.Name("downloadFailed")
    static let downloadProgressUpdated = Notification.Name("downloadProgressUpdated")
}
