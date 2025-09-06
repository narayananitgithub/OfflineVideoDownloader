# 📱 Offline Video Downloader

A feature-rich iOS video downloader app that supports offline playback, background resilience, and download lifecycle management.

## ✨ Features

### 🎯 Core Functionality
- **Download MP4 videos** from URLs and store securely in app's private storage
- **Offline playback** using native AVPlayerViewController
- **Background downloads** that continue even when app is killed or phone restarts
- **Storage space validation** before initiating downloads

### 🎨 Modern UI
- **Section headers** organizing videos by status (Downloading, Completed, Failed)
- **Real-time progress bars** with percentage indicators
- **Download time tracking** and file size display
- **Status indicators** with color-coded visual feedback
- **Card-based design** with modern styling

### ⚡ Advanced Features
- **Concurrent downloads** (up to 3 at once) with queue management
- **Pause/Resume** functionality for active downloads
- **Intelligent retry logic** (max 3 attempts) for failed downloads
- **30-day expiry system** with automatic cleanup
- **Push notifications** for download completion and expiry warnings
- **Swipe to delete** downloaded videos

### 🔧 Technical Implementation
- **URLSession** with background configuration for resilience
- **Core Data** for persistent storage and state management
- **UserNotifications** framework for alerts
- **Clean architecture** with MVVM pattern
- **Error handling** with network error detection

## 🚀 Getting Started

### Prerequisites
- Xcode 15.0+
- iOS 18.5+
- Swift 5.0+

### Installation
1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/OfflineVideoDownloader.git
   ```

2. Open the project in Xcode:
   ```bash
   cd OfflineVideoDownloader
   open OfflineVideoDownloader.xcodeproj
   ```

3. Build and run on simulator or device

### Usage
1. **Add Videos**: Tap the "+" button to add video URLs
2. **Monitor Progress**: View real-time download progress in the Downloading section
3. **Manage Downloads**: Pause, resume, or retry downloads as needed
4. **Play Videos**: Tap completed videos to play offline
5. **Clean Up**: Expired videos are automatically removed after 30 days

## 📱 Screenshots

The app features a clean, modern interface with:
- Organized sections for different download states
- Progress indicators with file size and time information
- Color-coded status indicators
- Intuitive controls for download management

## 🏗️ Architecture

### Core Components
- **VideoListViewController**: Main interface with sectioned table view
- **VideoTableViewCell**: Custom cell with progress tracking and controls
- **BackgroundDownloadManager**: Handles URLSession downloads and queue management
- **CoreDataManager**: Manages persistent storage and cleanup
- **DownloadedVideo**: Core Data model for video metadata

### Key Technologies
- **UIKit** for user interface
- **Core Data** for data persistence
- **URLSession** for network operations
- **UserNotifications** for alerts
- **AVFoundation** for video playback

## 🔄 Download Lifecycle

1. **Validation**: Check storage space and URL validity
2. **Queue Management**: Add to download queue if at capacity
3. **Background Download**: Use URLSession with background configuration
4. **Progress Tracking**: Real-time updates with percentage and file size
5. **Completion**: Move file to secure storage and update status
6. **Notification**: Alert user of completion
7. **Expiry Management**: Automatic cleanup after 30 days

## 🛠️ Development

### Project Structure
```
OfflineVideoDownloader/
├── UI/
│   └── Video/
│       ├── Cell/
│       │   └── VideoTableViewCell.swift
│       └── View/
│           └── VideoListViewController.swift
├── WebServiceManger/
│   ├── BackgroundDownloadManager.swift
│   ├── CoreDataManager.swift
│   └── DownloadedVideo+Extensions.swift
├── AppDelegate/
│   ├── AppDelegate.swift
│   └── SceneDelegate.swift
└── Coredata/
    └── OfflineVideoDownloader.xcdatamodeld/
```

### Testing
- Test with various video URLs
- Verify background download resilience
- Test concurrent download limits
- Validate storage space checking
- Test retry mechanism with network failures

## 📄 License

This project is available under the MIT License. See the LICENSE file for more details.

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📞 Support

If you have any questions or issues, please open an issue on GitHub.

---

**Built with ❤️ using Swift and UIKit**
