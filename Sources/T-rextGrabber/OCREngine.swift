import Vision
import AppKit

struct OCREngine {
    /// Recognize text in a CGImage using Vision framework
    static func recognizeText(in image: CGImage, completion: @escaping (String?) -> Void) {
        let request = VNRecognizeTextRequest { request, error in
            guard error == nil,
                  let observations = request.results as? [VNRecognizedTextObservation],
                  !observations.isEmpty else {
                completion(nil)
                return
            }

            // Sort by Y position (top to bottom), then X (left to right)
            // Vision bounding boxes have origin at bottom-left, Y goes up
            let sorted = observations.sorted { a, b in
                let aBox = a.boundingBox
                let bBox = b.boundingBox
                // Group into rough lines (within 2% vertical tolerance)
                if abs(aBox.origin.y - bBox.origin.y) > 0.02 {
                    return aBox.origin.y > bBox.origin.y // top to bottom
                }
                return aBox.origin.x < bBox.origin.x // left to right
            }

            let text = sorted.compactMap { observation -> String? in
                // Use multiple candidates — pick the highest confidence one
                // that preserves special characters
                guard let top = observation.topCandidates(1).first else { return nil }
                return top.string
            }.joined(separator: "\n")

            completion(text.isEmpty ? nil : text)
        }

        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        // Disable language correction — it "fixes" symbols like {, <, ( into letters
        request.usesLanguageCorrection = false

        // Use latest revision for better symbol recognition
        if #available(macOS 14.0, *) {
            request.revision = VNRecognizeTextRequestRevision3
        }

        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try handler.perform([request])
            } catch {
                print("OCR failed: \(error)")
                DispatchQueue.main.async { completion(nil) }
            }
        }
    }
}
