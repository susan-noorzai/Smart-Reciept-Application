//
//  ViewController.swift
//  SmartReceiptApp
//
//  Created by Chelsea Carter on 4/23/25.
//

import UIKit
import Vision
import CoreML
import CoreData
import VisionKit


class ScanReceiptViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    @IBOutlet weak var receiptImageView: UIImageView!
    @IBOutlet weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet weak var uploadReceiptButton: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        addGradientBackground()
    }
    
    @IBAction func didTapUploadReceipt(_ sender: UIButton) {
        presentImagePicker()
    }

    
    func presentImagePicker() {
        guard UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else {
            print("❌ Camera not available. Try .photoLibrary.")
            return
        }

        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary // change to .photoLibrary if testing on simulator
        picker.delegate = self
        present(picker, animated: true)
    }
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        picker.dismiss(animated: true)

        if let image = info[.originalImage] as? UIImage {
            receiptImageView.image = image
            activityIndicator.startAnimating() // ✅ show spinner

            performOCR(on: image)
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
        print("❌ User cancelled image picker.")
    }
    
    func performOCR(on image: UIImage) {

        guard let cgImage = image.cgImage else {
            print("❌ Failed to convert UIImage to CGImage")
            return
        }

        let requestHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let request = VNRecognizeTextRequest { request, error in
            if let error = error {
                print("❌ OCR error: \(error)")
                return
            }

            guard let observations = request.results as? [VNRecognizedTextObservation] else { return }

            let fullText = observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
            print("🧾 OCR Text:\n\(fullText)")

            let predictedCategory = self.predictCategory(from: fullText)
            print("🧠 Predicted Category: \(predictedCategory)")

            // 👇 ADD THESE EXTRACTIONS
            let vendor = self.extractVendor(from: fullText)
            print("🔍 Vendor extracted: \(vendor)")
            let date = self.extractDate(from: fullText)
            let total = self.extractTotal(from: fullText)

            DispatchQueue.main.async {
                self.uploadReceiptButton.isEnabled = false
                self.uploadReceiptButton.alpha = 0.5 // visually dim it
                self.activityIndicator.startAnimating()
                
                // Convert the date string to a Date object
                let formatter = DateFormatter()
                formatter.dateFormat = date.count == 8 ? "MM/dd/yy" : "MM/dd/yyyy"
                let dateObj = formatter.date(from: date) ?? Date() // fallback to now

                // Convert the total to Double
                let cleanedTotal = total.replacingOccurrences(of: "$", with: "")
                guard let totalDouble = Double(cleanedTotal) else {
                    print("❌ Invalid total format: \(total)")
                    self.activityIndicator.stopAnimating()
                    return
                }

                // Save to Core Data via ReceiptManager
                if let savedReceipt = ReceiptManager.shared.saveReceipt(
                        vendor: vendor,
                        total: totalDouble,
                        date: dateObj,
                        category: predictedCategory,
                        image: image
                    ) {
                        self.activityIndicator.stopAnimating()

                        self.goToResultScreen(
                            image: image,
                            vendor: vendor,
                            date: date,
                            total: total,
                            category: predictedCategory,
                            savedReceipt: savedReceipt
                        )
                    } else {
                        print("❌ Failed to save receipt")
                        self.activityIndicator.stopAnimating()
                    }
            }
        }

        request.recognitionLevel = .accurate

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try requestHandler.perform([request])
            } catch {
                print("❌ Failed to perform OCR: \(error)")
            }
        }
    }
    
    func predictCategory(from text: String) -> String {
        do {
            let model = try ReceiptCategoryClassifier(configuration: MLModelConfiguration())
            let prediction = try model.prediction(text: text)
            
            // 🔍 See what feature names are actually present
            print("📦 Prediction feature keys: \(prediction.featureNames)")
            return prediction.label
        } catch {
            print("❌ CoreML prediction error: \(error)")
            return "Other"
        }
    }
    
    func goToResultScreen(image: UIImage, vendor: String, date: String, total: String, category: String, savedReceipt: Receipt) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let resultVC = storyboard.instantiateViewController(withIdentifier: "ResultViewController") as? ResultViewController {
            resultVC.receiptImage = image
            resultVC.vendor = vendor
            resultVC.date = date
            resultVC.total = total
            resultVC.predictedCategory = category
            resultVC.receipt = savedReceipt
            self.navigationController?.pushViewController(resultVC, animated: true)
        }
    }
    
    func extractVendor(from text: String) -> String {
        let lines = text.components(separatedBy: "\n")
        for line in lines {
            let lower = line.lowercased()
            if lower.contains("whole foods") {
                return "Whole Foods"
            }
        }
        return "Unknown Vendor"
    }

    func extractDate(from text: String) -> String {
        let datePatterns = ["\\d{2}/\\d{2}/\\d{4}", "\\d{4}-\\d{2}-\\d{2}"]  // mm/dd/yyyy or yyyy-mm-dd
        for pattern in datePatterns {
            if let match = text.range(of: pattern, options: .regularExpression) {
                return String(text[match])
            }
        }
        return "Unknown Date"
    }

    func extractTotal(from text: String) -> String {
        let lines = text.lowercased().components(separatedBy: "\n")
        let totalKeywords = ["total", "amount due", "balance due"]

        for (i, line) in lines.enumerated() {
            for keyword in totalKeywords {
                if line.contains(keyword) {
                    // Extract all numbers on this line
                    let numberMatches = line.matches(for: "\\d+(\\.\\d{2})")
                    let validNumbers = numberMatches.compactMap { Double($0) }.filter { $0 > 1 && $0 < 1000 }

                    if let lastNumber = validNumbers.last {
                        return String(format: "$%.2f", lastNumber)
                    }

                    // Try next line
                    if i + 1 < lines.count {
                        let nextMatches = lines[i + 1].matches(for: "\\d+(\\.\\d{2})")
                        let nextValidNumbers = nextMatches.compactMap { Double($0) }.filter { $0 > 1 && $0 < 1000 }
                        if let lastNumber = nextValidNumbers.last {
                            return String(format: "$%.2f", lastNumber)
                        }
                    }
                }
            }
        }

        // Fallback to highest number in receipt text
        let fallbackMatches = text.matches(for: "\\d+(\\.\\d{2})")
        let fallbackValues = fallbackMatches.compactMap { Double($0) }.filter { $0 > 1 && $0 < 1000 }

        if let maxVal = fallbackValues.max() {
            return String(format: "$%.2f", maxVal)
        }

        return "Unknown Total"
    }
}

extension String {
    func matches(for regex: String) -> [String] {
        do {
            let regex = try NSRegularExpression(pattern: regex)
            let results = regex.matches(in: self, range: NSRange(self.startIndex..., in: self))
            return results.compactMap { Range($0.range, in: self).map { String(self[$0]) } }
        } catch {
            print("Regex error: \(error)")
            return []
        }
    }
}
