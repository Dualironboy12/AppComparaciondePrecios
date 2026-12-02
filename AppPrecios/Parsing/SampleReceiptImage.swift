import Foundation
import UIKit

enum SampleReceiptImage {
    @MainActor
    static func pngData() -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 900, height: 1200))
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 900, height: 1200))
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 12
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 36, weight: .semibold),
                .foregroundColor: UIColor.black,
                .paragraphStyle: paragraph,
            ]
            SampleReceipt.text.draw(
                in: CGRect(x: 40, y: 60, width: 820, height: 1080),
                withAttributes: attributes
            )
        }
        return image.pngData() ?? Data()
    }
}
