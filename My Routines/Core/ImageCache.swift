import SwiftUI
import Combine

/// An in-memory cache for images
class ImageCache {
    static let shared = ImageCache()
    
    private var cache = NSCache<NSString, UIImage>()
    
    private init() {
        // Configure cache limits
        cache.countLimit = 100
        // Set memory limit to approximately 50MB (assuming average image size)
        cache.totalCostLimit = 50 * 1024 * 1024
    }
    
    func image(for url: URL) -> UIImage? {
        return cache.object(forKey: url.absoluteString as NSString)
    }
    
    func insertImage(_ image: UIImage, for url: URL) {
        // Estimate image cost based on its size in bytes
        let cost = Int(image.jpegData(compressionQuality: 0.8)?.count ?? 0)
        cache.setObject(image, forKey: url.absoluteString as NSString, cost: cost)
    }
    
    func removeImage(for url: URL) {
        cache.removeObject(forKey: url.absoluteString as NSString)
    }
    
    func removeAllImages() {
        cache.removeAllObjects()
    }
}

/// A SwiftUI view that asynchronously loads and displays an image, with caching
struct CachedAsyncImage<Content: View>: View {
    /// Represents the phase of the asynchronous image loading operation
    enum Phase {
        /// No image is loaded
        case empty
        
        /// An image succesfully loaded
        case success(Image)
        
        /// An image failed to load with an error
        case failure(Error)
    }
    
    private let url: URL?
    private let scale: CGFloat
    private let content: (Phase) -> Content
    
    @State private var phase: Phase = .empty
    
    /// Creates a view that asynchronously loads and displays an image
    /// - Parameters:
    ///   - url: The URL of the image to display
    ///   - scale: The scale to use for the image
    ///   - content: A closure that takes the loading phase as input and returns a view that's
    ///     displayed for the specified phase
    public init(url: URL?, scale: CGFloat = 1, @ViewBuilder content: @escaping (Phase) -> Content) {
        self.url = url
        self.scale = scale
        self.content = content
    }
    
    var body: some View {
        content(phase)
            .onAppear {
                loadImage()
            }
    }
    
    private func loadImage() {
        guard let url = url else {
            return
        }
        
        // Check cache first
        if let cachedImage = ImageCache.shared.image(for: url) {
            phase = .success(Image(uiImage: cachedImage))
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                DispatchQueue.main.async {
                    self.phase = .failure(error)
                }
                return
            }
            
            guard let data = data, let uiImage = UIImage(data: data) else {
                DispatchQueue.main.async {
                    self.phase = .failure(NSError(domain: "CachedAsyncImageError", code: -1,
                        userInfo: [NSLocalizedDescriptionKey: "Failed to load image"]))
                }
                return
            }
            
            // Store in cache
            ImageCache.shared.insertImage(uiImage, for: url)
            
            // Update UI on main thread
            DispatchQueue.main.async {
                self.phase = .success(Image(uiImage: uiImage))
            }
        }.resume()
    }
}

// Convenience API similar to AsyncImage's content transform initializer
extension CachedAsyncImage where Content == AnyView {
    init<I: View, P: View>(
        url: URL?,
        scale: CGFloat = 1,
        @ViewBuilder content: @escaping (Image) -> I,
        @ViewBuilder placeholder: @escaping () -> P
    ) {
        self.init(url: url, scale: scale) { phase in
            let view: AnyView
            switch phase {
            case .success(let image):
                view = AnyView(content(image))
            default:
                view = AnyView(placeholder())
            }
            return view
        }
    }
}
