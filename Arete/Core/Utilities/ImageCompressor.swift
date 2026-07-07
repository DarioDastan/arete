import UIKit

/// Downscale + JPEG-compress picked photos before upload so posts stay light.
enum ImageCompressor {
    static func jpegData(from data: Data, maxDimension: CGFloat = 1600, quality: CGFloat = 0.8, maxBytes: Int? = nil) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let largest = max(image.size.width, image.size.height)
        let resized: UIImage
        if largest > maxDimension {
            let scale = maxDimension / largest
            let target = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            let renderer = UIGraphicsImageRenderer(size: target)
            resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: target)) }
        } else {
            resized = image
        }
        var q = quality
        var jpeg = resized.jpegData(compressionQuality: q)
        if let maxBytes {
            // Step quality down until the byte budget holds (0.4 floor).
            while let d = jpeg, d.count > maxBytes, q > 0.4 {
                q -= 0.1
                jpeg = resized.jpegData(compressionQuality: q)
            }
        }
        return jpeg
    }
}
