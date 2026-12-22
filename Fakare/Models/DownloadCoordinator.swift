import WebKit
import UIKit

/// Saves finished downloads into the app's Documents/Downloads folder and
/// hands them to the standard share sheet so the person can save or send them on.
final class DownloadCoordinator: NSObject, WKDownloadDelegate {
    static let shared = DownloadCoordinator()

    private var destinationsByDownload: [ObjectIdentifier: URL] = [:]

    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                  suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Downloads", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        var destination = folder.appendingPathComponent(suggestedFilename)
        var counter = 1
        while FileManager.default.fileExists(atPath: destination.path) {
            let ext = destination.pathExtension
            let base = destination.deletingPathExtension().lastPathComponent
            destination = folder.appendingPathComponent("\(base) (\(counter)).\(ext)")
            counter += 1
        }

        destinationsByDownload[ObjectIdentifier(download)] = destination
        completionHandler(destination)
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let url = destinationsByDownload[ObjectIdentifier(download)] else { return }
        destinationsByDownload[ObjectIdentifier(download)] = nil

        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .fakareDownloadFinished, object: url)
        }
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        destinationsByDownload[ObjectIdentifier(download)] = nil
    }
}

extension Notification.Name {
    static let fakareDownloadFinished = Notification.Name("FakareDownloadFinished")
}
