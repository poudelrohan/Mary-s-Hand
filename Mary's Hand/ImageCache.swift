import SwiftUI

// MARK: - Image Cache Manager
// Singleton NSCache that stores decoded UIImages keyed by FoodItem ID.
// Prevents UIImage(data:) from being called on every SwiftUI body recompute.

final class ImageCacheManager {
    static let shared = ImageCacheManager()

    private let cache = NSCache<NSString, UIImage>()

    private init() {
        cache.countLimit = 60
        cache.totalCostLimit = 50 * 1024 * 1024 // 50 MB
    }

    func image(for key: String, data: Data?) -> UIImage? {
        // Check cache first
        if let cached = cache.object(forKey: key as NSString) {
            return cached
        }

        // Decode and cache
        guard let data = data, let decoded = UIImage(data: data) else {
            return nil
        }

        cache.setObject(decoded, forKey: key as NSString, cost: data.count)
        return decoded
    }

    func clear() {
        cache.removeAllObjects()
    }
}

// MARK: - CachedItemImage View
// Drop-in replacement for the repeated UIImage(data:) pattern across all views.
struct CachedItemImage: View {
    let itemID: String
    let imageData: Data?
    var contentMode: ContentMode = .fill

    @State private var uiImage: UIImage?

    var body: some View {
        Group {
            if let uiImage = uiImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                Color.clear
            }
        }
        .task(id: itemID) {
            uiImage = ImageCacheManager.shared.image(for: itemID, data: imageData)
        }
    }

    /// Whether an image was found
    var hasImage: Bool {
        uiImage != nil
    }
}

// MARK: - Convenience for FoodItem
extension CachedItemImage {
    init(item: FoodItem, contentMode: ContentMode = .fill) {
        self.init(
            itemID: item.id.uuidString,
            imageData: item.imageData,
            contentMode: contentMode
        )
    }
}
