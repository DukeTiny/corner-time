import AppKit
import Darwin

final class AppInstance {
    private let lock: Int32

    init?(identifier: String, receiver: NSObject, reopen: Selector) {
        let notifications = DistributedNotificationCenter.default()
        let name = Notification.Name("\(identifier).show-settings")
        // Subscribe before taking the lock so a concurrent launch can always reach the owner.
        notifications.addObserver(receiver, selector: reopen, name: name, object: nil, suspensionBehavior: .deliverImmediately)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(identifier).instance.lock")
        let descriptor = open(url.path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else {
            perror("Corner Time instance lock")
            exit(EXIT_FAILURE)
        }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            let error = errno
            close(descriptor)
            guard error == EWOULDBLOCK else {
                errno = error
                perror("Corner Time instance lock")
                exit(EXIT_FAILURE)
            }
            notifications.postNotificationName(name, object: nil, userInfo: nil, deliverImmediately: true)
            return nil
        }
        lock = descriptor
    }

    deinit { close(lock) }
}
