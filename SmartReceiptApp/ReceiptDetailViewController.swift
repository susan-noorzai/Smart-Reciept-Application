//
//  ReceiptDetailViewController.swift
//  SmartReceiptApp
//
//  Created by Chelsea Carter on 4/30/25.
//

import UIKit

class ReceiptDetailViewController: UIViewController {
    
    var receipt: Receipt?  // Pass this from the table view
    
    @IBOutlet weak var vendorLabel: UILabel!
    @IBOutlet weak var dateLabel: UILabel!
    @IBOutlet weak var totalLabel: UILabel!
    @IBOutlet weak var categoryLabel: UILabel!
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var receiptImageView: UIImageView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        addGradientBackground()
        
        if let receipt = receipt {
            displayReceipt()
        } else {
            showEmptyState()
        }
    }
    
    func showEmptyState() {
        titleLabel.text = "Select a Receipt"
        vendorLabel.text = ""
        dateLabel.text = ""
        totalLabel.text = ""
        categoryLabel.text = ""
        receiptImageView.image = UIImage(systemName: "photo")
    }
    
    @objc func displayReceipt() {
        guard let receipt = receipt else {
            // Hide or reset the UI for empty state
            titleLabel.text = "Select a Receipt"
            vendorLabel.text = ""
            dateLabel.text = ""
            totalLabel.text = ""
            categoryLabel.text = ""
            receiptImageView.image = UIImage(systemName: "doc.text.image") // fallback icon
            return
        }

        let vendorText = receipt.vendor ?? "Unknown Vendor"
        vendorLabel.text = vendorText

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        let dateText = receipt.date != nil ? dateFormatter.string(from: receipt.date!) : "No Date"
        dateLabel.text = dateText

        titleLabel.text = "Receipt Details"
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.7

        totalLabel.text = receipt.total != nil ? "$\(receipt.total)" : "No Total"
        categoryLabel.text = receipt.category ?? "No Category"

        if let imageData = receipt.imageData, let image = UIImage(data: imageData) {
            receiptImageView.image = image
        } else {
            receiptImageView.image = UIImage(systemName: "photo")
        }
    }
}
