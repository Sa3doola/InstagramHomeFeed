import UIKit
import ObjectiveC

private var taskIdKey: UInt8 = 0

extension UIImageView {

    private var currentTaskId: UUID? {
        get { objc_getAssociatedObject(self, &taskIdKey) as? UUID }
        set { objc_setAssociatedObject(self, &taskIdKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    func loadImage(from url: URL?, placeholder: UIImage? = nil) {
        cancelImageLoad()
        image = placeholder ?? nil

        guard let url = url else { return }

        let taskId = ImageLoaderService.shared.loadImage(from: url) { [weak self] loadedImage in
            guard let self = self else { return }
            if let loadedImage = loadedImage {
                self.image = loadedImage
            }
            self.currentTaskId = nil
        }
        currentTaskId = taskId
    }

    func cancelImageLoad() {
        if let taskId = currentTaskId {
            ImageLoaderService.shared.cancel(taskId: taskId)
            currentTaskId = nil
        }
    }
}
