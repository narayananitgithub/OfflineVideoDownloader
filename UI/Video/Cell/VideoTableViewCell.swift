//
//  VideoTableViewCell.swift
//  OfflineVideoDownloader
//
//  Created by Narayanasamy on 05/09/25.
//

import UIKit
import AVFoundation

// MARK: - Circular Progress View
class CircularProgressView: UIView {
    private var progressLayer = CAShapeLayer()
    private var trackLayer = CAShapeLayer()
    
    var progress: Float = 0.0 {
        didSet {
            updateProgress()
        }
    }
    
    var progressColor: UIColor = .systemBlue {
        didSet {
            progressLayer.strokeColor = progressColor.cgColor
        }
    }
    
    var trackColor: UIColor = .systemGray5 {
        didSet {
            trackLayer.strokeColor = trackColor.cgColor
        }
    }
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayers()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayers()
    }
    
    private func setupLayers() {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = min(bounds.width, bounds.height) / 2 - 5
        let circularPath = UIBezierPath(arcCenter: center, radius: radius, startAngle: -CGFloat.pi / 2, endAngle: 2 * CGFloat.pi - CGFloat.pi / 2, clockwise: true)
        
        // Track layer
        trackLayer.path = circularPath.cgPath
        trackLayer.fillColor = UIColor.clear.cgColor
        trackLayer.strokeColor = trackColor.cgColor
        trackLayer.lineWidth = 4
        trackLayer.lineCap = .round
        layer.addSublayer(trackLayer)
        
        // Progress layer
        progressLayer.path = circularPath.cgPath
        progressLayer.fillColor = UIColor.clear.cgColor
        progressLayer.strokeColor = progressColor.cgColor
        progressLayer.lineWidth = 4
        progressLayer.lineCap = .round
        progressLayer.strokeEnd = 0
        layer.addSublayer(progressLayer)
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        setupLayers()
    }
    
    private func updateProgress() {
        progressLayer.strokeEnd = CGFloat(progress)
    }
    
    func animateProgress(to value: Float, duration: TimeInterval = 0.3) {
        let animation = CABasicAnimation(keyPath: "strokeEnd")
        animation.fromValue = progressLayer.strokeEnd
        animation.toValue = value
        animation.duration = duration
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        progressLayer.strokeEnd = CGFloat(value)
        progressLayer.add(animation, forKey: "progressAnimation")
        progress = value
    }
}

protocol VideoTableViewCellDelegate: AnyObject {
    func didTapPauseResume(for video: DownloadedVideo)
    func didTapRetry(for video: DownloadedVideo)
    func didTapPlay(for video: DownloadedVideo)
}

class VideoTableViewCell: UITableViewCell {
    weak var delegate: VideoTableViewCellDelegate?
    private var video: DownloadedVideo?
    
    private let containerView = UIView()
    private let titleLabel = UILabel()
    private let statusLabel = UILabel()
    private let progressView = UIProgressView()
    private let progressLabel = UILabel()
    private let actionButton = UIButton(type: .system)
    private let remainingDaysLabel = UILabel()
    private let downloadTimeLabel = UILabel()
    private let fileSizeLabel = UILabel()
    private let statusIndicatorView = UIView()
    
    // Circular Progress Indicator
    private let circularProgressView = CircularProgressView()
    private let progressPercentageLabel = UILabel()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    private func setupUI() {
        // Setup container view
        containerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.backgroundColor = UIColor.systemBackground
        containerView.layer.cornerRadius = 12
        containerView.layer.shadowColor = UIColor.black.cgColor
        containerView.layer.shadowOffset = CGSize(width: 0, height: 1)
        containerView.layer.shadowOpacity = 0.1
        containerView.layer.shadowRadius = 2
        contentView.addSubview(containerView)
        
        // Add all UI elements to container
        [statusIndicatorView, titleLabel, statusLabel, progressView, progressLabel, actionButton, remainingDaysLabel, downloadTimeLabel, fileSizeLabel, circularProgressView, progressPercentageLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            containerView.addSubview($0)
        }
        
        // Configure labels
        titleLabel.font = UIFont.boldSystemFont(ofSize: 16)
        titleLabel.numberOfLines = 2
        
        statusLabel.font = UIFont.systemFont(ofSize: 14)
        statusLabel.textColor = .systemGray
        
        progressLabel.font = UIFont.systemFont(ofSize: 12)
        progressLabel.textColor = .systemBlue
        progressLabel.textAlignment = .right
        
        remainingDaysLabel.font = UIFont.systemFont(ofSize: 12)
        remainingDaysLabel.textColor = .systemBlue
        
        downloadTimeLabel.font = UIFont.systemFont(ofSize: 11)
        downloadTimeLabel.textColor = .systemGray
        
        fileSizeLabel.font = UIFont.systemFont(ofSize: 11)
        fileSizeLabel.textColor = .systemGray
        
        // Configure circular progress view
        circularProgressView.progressColor = .systemBlue
        circularProgressView.trackColor = .systemGray5
        
        // Configure progress percentage label
        progressPercentageLabel.font = UIFont.boldSystemFont(ofSize: 12)
        progressPercentageLabel.textColor = .systemBlue
        progressPercentageLabel.textAlignment = .center
        
        // Configure progress view
        progressView.progressTintColor = .systemBlue
        progressView.trackTintColor = .systemGray5
        progressView.layer.cornerRadius = 2
        progressView.clipsToBounds = true
        
        // Configure action button
        actionButton.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        actionButton.backgroundColor = .systemBlue
        actionButton.setTitleColor(.white, for: .normal)
        actionButton.layer.cornerRadius = 8
        actionButton.addTarget(self, action: #selector(actionButtonTapped), for: .touchUpInside)
        
        // Configure status indicator
        statusIndicatorView.layer.cornerRadius = 4
        statusIndicatorView.backgroundColor = .systemGray
        
        NSLayoutConstraint.activate([
            // Container view constraints
            containerView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            containerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            containerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            containerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),
            
            // Status indicator
            statusIndicatorView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 12),
            statusIndicatorView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            statusIndicatorView.widthAnchor.constraint(equalToConstant: 8),
            statusIndicatorView.heightAnchor.constraint(equalToConstant: 8),
            
            // Title label
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: statusIndicatorView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: actionButton.leadingAnchor, constant: -12),
            
            // Status label
            statusLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            statusLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            statusLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            
            // Progress view
            progressView.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 8),
            progressView.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: progressLabel.leadingAnchor, constant: -8),
            progressView.heightAnchor.constraint(equalToConstant: 4),
            
            // Progress label
            progressLabel.centerYAnchor.constraint(equalTo: progressView.centerYAnchor),
            progressLabel.trailingAnchor.constraint(equalTo: actionButton.leadingAnchor, constant: -12),
            progressLabel.widthAnchor.constraint(equalToConstant: 50),
            
            // Bottom row labels
            remainingDaysLabel.topAnchor.constraint(equalTo: progressView.bottomAnchor, constant: 8),
            remainingDaysLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            remainingDaysLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -12),
            
            downloadTimeLabel.centerYAnchor.constraint(equalTo: remainingDaysLabel.centerYAnchor),
            downloadTimeLabel.leadingAnchor.constraint(equalTo: remainingDaysLabel.trailingAnchor, constant: 16),
            
            fileSizeLabel.centerYAnchor.constraint(equalTo: remainingDaysLabel.centerYAnchor),
            fileSizeLabel.leadingAnchor.constraint(equalTo: downloadTimeLabel.trailingAnchor, constant: 16),
            fileSizeLabel.trailingAnchor.constraint(lessThanOrEqualTo: actionButton.leadingAnchor, constant: -12),
            
            // Circular progress view
            circularProgressView.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            circularProgressView.trailingAnchor.constraint(equalTo: actionButton.leadingAnchor, constant: -12),
            circularProgressView.widthAnchor.constraint(equalToConstant: 50),
            circularProgressView.heightAnchor.constraint(equalToConstant: 50),
            
            // Progress percentage label
            progressPercentageLabel.centerXAnchor.constraint(equalTo: circularProgressView.centerXAnchor),
            progressPercentageLabel.centerYAnchor.constraint(equalTo: circularProgressView.centerYAnchor),
            
            // Action button
            actionButton.centerYAnchor.constraint(equalTo: containerView.centerYAnchor),
            actionButton.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -12),
            actionButton.widthAnchor.constraint(equalToConstant: 80),
            actionButton.heightAnchor.constraint(equalToConstant: 32)
        ])
    }
    
    private func isVideoExpired(_ video: DownloadedVideo) -> Bool {
        guard let expiry = video.expiryDate else { return false }
        return Date() > expiry
    }
    
    private func remainingDays(for video: DownloadedVideo) -> Int {
        guard let expiry = video.expiryDate else { return 0 }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: expiry).day ?? 0
        return max(0, days)
    }
    
    func configure(with video: DownloadedVideo) {
        self.video = video
        titleLabel.text = video.title
        
        // Configure file size display
        if video.fileSize > 0 {
            fileSizeLabel.text = formatFileSize(video.fileSize)
        } else {
            fileSizeLabel.text = "Unknown size"
        }
        
        // Configure download time display
        if let downloadDate = video.downloadDate {
            downloadTimeLabel.text = formatDownloadTime(downloadDate)
        } else {
            downloadTimeLabel.text = "Not started"
        }
        
        switch video.downloadStatus {
        case "downloading":
            statusLabel.text = "Downloading..."
            statusLabel.textColor = .systemBlue
            progressView.progress = video.downloadProgress
            progressView.isHidden = false
            progressLabel.text = "\(Int(video.downloadProgress * 100))%"
            progressLabel.isHidden = false
            
            // Circular progress
            circularProgressView.isHidden = false
            circularProgressView.progressColor = .systemBlue
            circularProgressView.animateProgress(to: video.downloadProgress)
            progressPercentageLabel.text = "\(Int(video.downloadProgress * 100))%"
            progressPercentageLabel.isHidden = false
            
            actionButton.setTitle("Pause", for: .normal)
            actionButton.backgroundColor = .systemOrange
            actionButton.isEnabled = true
            statusIndicatorView.backgroundColor = .systemBlue
            
        case "paused":
            statusLabel.text = "Paused"
            statusLabel.textColor = .systemOrange
            progressView.progress = video.downloadProgress
            progressView.isHidden = false
            progressLabel.text = "\(Int(video.downloadProgress * 100))%"
            progressLabel.isHidden = false
            
            // Circular progress
            circularProgressView.isHidden = false
            circularProgressView.progressColor = .systemOrange
            circularProgressView.animateProgress(to: video.downloadProgress)
            progressPercentageLabel.text = "\(Int(video.downloadProgress * 100))%"
            progressPercentageLabel.isHidden = false
            
            actionButton.setTitle("Resume", for: .normal)
            actionButton.backgroundColor = .systemBlue
            actionButton.isEnabled = true
            statusIndicatorView.backgroundColor = .systemOrange
            
        case "completed":
            if isVideoExpired(video) {
                statusLabel.text = "Expired"
                statusLabel.textColor = .systemRed
                actionButton.setTitle("Expired", for: .normal)
                actionButton.backgroundColor = .systemGray
                actionButton.isEnabled = false
                statusIndicatorView.backgroundColor = .systemRed
                
                // Circular progress - expired
                circularProgressView.isHidden = false
                circularProgressView.progressColor = .systemRed
                circularProgressView.animateProgress(to: 1.0)
                progressPercentageLabel.text = "EXP"
                progressPercentageLabel.isHidden = false
            } else {
                statusLabel.text = "Ready to watch"
                statusLabel.textColor = .systemGreen
                actionButton.setTitle("Play", for: .normal)
                actionButton.backgroundColor = .systemGreen
                actionButton.isEnabled = true
                statusIndicatorView.backgroundColor = .systemGreen
                
                // Circular progress - completed
                circularProgressView.isHidden = false
                circularProgressView.progressColor = .systemGreen
                circularProgressView.animateProgress(to: 1.0)
                progressPercentageLabel.text = "✓"
                progressPercentageLabel.isHidden = false
            }
            progressView.isHidden = true
            progressLabel.isHidden = true
            
        case "failed":
            let retryText = video.retryCount > 0 ? " (Retry \(video.retryCount)/3)" : ""
            statusLabel.text = "Download failed\(retryText)"
            statusLabel.textColor = .systemRed
            progressView.isHidden = true
            progressLabel.isHidden = true
            
            // Circular progress - failed
            circularProgressView.isHidden = false
            circularProgressView.progressColor = .systemRed
            circularProgressView.animateProgress(to: 0.0)
            progressPercentageLabel.text = "✗"
            progressPercentageLabel.isHidden = false
            
            actionButton.setTitle("Retry", for: .normal)
            actionButton.backgroundColor = video.retryCount >= 3 ? .systemGray : .systemRed
            actionButton.isEnabled = video.retryCount < 3
            statusIndicatorView.backgroundColor = .systemRed
            
        default:
            statusLabel.text = "Queued for download"
            statusLabel.textColor = .systemGray
            progressView.isHidden = true
            progressLabel.isHidden = true
            
            // Circular progress - queued
            circularProgressView.isHidden = false
            circularProgressView.progressColor = .systemGray
            circularProgressView.animateProgress(to: 0.0)
            progressPercentageLabel.text = "⏳"
            progressPercentageLabel.isHidden = false
            
            actionButton.setTitle("Start", for: .normal)
            actionButton.backgroundColor = .systemBlue
            actionButton.isEnabled = true
            statusIndicatorView.backgroundColor = .systemGray
        }
        
        // Configure remaining days
        if isVideoExpired(video) {
            remainingDaysLabel.text = "Expired"
            remainingDaysLabel.textColor = .systemRed
        } else {
            let days = remainingDays(for: video)
            remainingDaysLabel.text = "\(days) days left"
            remainingDaysLabel.textColor = days <= 3 ? .systemRed : .systemBlue
        }
    }
    
    private func formatFileSize(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
    
    private func formatDownloadTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    func updateProgress(_ progress: Float) {
        circularProgressView.animateProgress(to: progress)
        progressPercentageLabel.text = "\(Int(progress * 100))%"
        progressView.progress = progress
        progressLabel.text = "\(Int(progress * 100))%"
    }
    
    @objc private func actionButtonTapped() {
        guard let video = video else { return }
        
        switch video.downloadStatus {
        case "downloading":
            delegate?.didTapPauseResume(for: video)
        case "paused":
            delegate?.didTapPauseResume(for: video)
        case "failed":
            delegate?.didTapRetry(for: video)
        case "completed":
            if !isVideoExpired(video) {
                delegate?.didTapPlay(for: video)
            }
        default:
            break
        }
    }
}
