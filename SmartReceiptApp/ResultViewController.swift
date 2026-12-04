//
//  ResultViewController.swift
//  SmartReceiptApp
//
//  Created by Chelsea Carter on 4/28/25.
//
import CoreML
import UIKit

class ResultViewController: UIViewController, UIPickerViewDelegate, UIPickerViewDataSource {
    
    var receipt: Receipt?
    var receiptImage: UIImage?
    var date: String?
    var vendor: String?
    var total: String?
    var predictedCategory: String?
    
    var categories: [String] = {
        do {
            let model = try ReceiptCategoryClassifier(configuration: MLModelConfiguration())
            return model.model.modelDescription.classLabels as? [String] ?? ["Other"]
        } catch {
            print("❌ Could not load category labels from model")
            return ["Other"]
        }
    }()

    @IBOutlet weak var receiptImageView: UIImageView!
    
    // These are the VALUE labels (not the titles like "Vendor:")
    @IBOutlet weak var vendorValueLabel: UILabel!
    @IBOutlet weak var dateValueLabel: UILabel!
    @IBOutlet weak var totalValueLabel: UILabel!
    @IBOutlet weak var categoryValueLabel: UILabel!
    
    @IBOutlet weak var vendorTextField: UITextField!
    @IBOutlet weak var dateTextField: UITextField!
    @IBOutlet weak var totalTextField: UITextField!
    @IBOutlet weak var categoryTextField: UITextField!
    
    @IBOutlet weak var editButton: UIButton!
    @IBOutlet weak var saveButton: UIButton!
    @IBOutlet weak var discardButton: UIButton!
    @IBOutlet weak var viewHistoryButton: UIButton!
    @IBOutlet weak var addAnotherReceiptButton: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        addGradientBackground()
        
        self.title = ""
        
        receiptImageView.image = receiptImage
        
        // Set initial label values
        vendorValueLabel.text = vendor ?? "Unknown"
        dateValueLabel.text = date ?? "Unknown"
        totalValueLabel.text = total ?? "Unknown"
        categoryValueLabel.text = predictedCategory ?? "Unknown"
        
        let categoryPicker = UIPickerView()
        categoryPicker.delegate = self
        categoryPicker.dataSource = self
        categoryTextField.inputView = categoryPicker

        // Create a toolbar with a "Done" button
        let toolbar = UIToolbar()
        toolbar.sizeToFit()

        let doneButton = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(dismissCategoryPicker))
        toolbar.setItems([doneButton], animated: false)
        toolbar.isUserInteractionEnabled = true

        categoryTextField.inputAccessoryView = toolbar
        
        // Start in view mode
        toggleEditMode(enabled: false)
        
        // 🔹 Style Buttons
        styleButton(editButton, backgroundColor: UIColor.systemPink.withAlphaComponent(0.2))
        styleButton(saveButton, backgroundColor: UIColor.systemGreen.withAlphaComponent(0.2))
        styleButton(discardButton, backgroundColor: UIColor.systemRed.withAlphaComponent(0.2))
        styleButton(viewHistoryButton, backgroundColor: UIColor.systemBlue.withAlphaComponent(0.1))
        styleButton(addAnotherReceiptButton, backgroundColor: UIColor.systemBlue.withAlphaComponent(0.1))
    }
    
    func styleButton(_ button: UIButton, backgroundColor: UIColor) {
        button.layer.cornerRadius = 10
        button.clipsToBounds = true
        button.backgroundColor = backgroundColor
        button.setTitleColor(.systemBlue, for: .normal)
        button.setTitleColor(.gray, for: .highlighted)
    }
    
    @IBAction func didTapEditButton(_ sender: UIButton) {
        toggleEditMode(enabled: true)

        vendorTextField.text = vendor
        dateTextField.text = date
        totalTextField.text = total
        categoryTextField.text = predictedCategory
    }
    
    @IBAction func didTapSaveButton(_ sender: UIButton) {
        vendor = vendorTextField.text
        date = dateTextField.text
        total = totalTextField.text
        predictedCategory = categoryTextField.text

        // 🚨 Validate Vendor
        guard let vendor = vendor, !vendor.trimmingCharacters(in: .whitespaces).isEmpty else {
            showAlert(title: "Invalid Vendor", message: "Please enter a vendor name.")
            return
        }

        // 🚨 Validate Date Format
        guard let parsedDate = parseDate(from: date), dateTextField.text != "" else {
            showAlert(title: "Invalid Date", message: "Please enter a valid date in MM/DD/YYYY format.")
            return
        }

        // 🚨 Validate Total
        guard let totalString = total?.replacingOccurrences(of: "$", with: ""),
              let totalDouble = Double(totalString) else {
            showAlert(title: "Invalid Total", message: "Please enter a valid number (e.g., 12.34).")
            return
        }

        // Update labels
        vendorValueLabel.text = vendor
        dateValueLabel.text = date ?? "Unknown"
        totalValueLabel.text = total ?? "Unknown"
        categoryValueLabel.text = predictedCategory ?? "Unknown"

        // Save to Core Data
        if let receipt = receipt {
            receipt.vendor = vendor
            receipt.category = predictedCategory
            receipt.date = parsedDate
            receipt.total = totalDouble

            do {
                try receipt.managedObjectContext?.save()
                print("✅ Changes saved to Core Data")
            } catch {
                print("❌ Failed to save receipt: \(error.localizedDescription)")
                return // Stop here if save failed
            }
        }

        toggleEditMode(enabled: false)

        // Navigate to the history page
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let historyVC = storyboard.instantiateViewController(withIdentifier: "HistoryTableViewController") as? HistoryTableViewController {
            self.navigationController?.pushViewController(historyVC, animated: true)
        }
    }

    @IBAction func didTapDiscardButton(_ sender: UIButton) {
        vendorTextField.text = vendor
        dateTextField.text = date
        totalTextField.text = total
        categoryTextField.text = predictedCategory

        toggleEditMode(enabled: false)
    }
    
    func toggleEditMode(enabled: Bool) {
        // Toggle value labels and text fields
        vendorValueLabel.isHidden = enabled
        dateValueLabel.isHidden = enabled
        totalValueLabel.isHidden = enabled
        categoryValueLabel.isHidden = enabled

        vendorTextField.isHidden = !enabled
        dateTextField.isHidden = !enabled
        totalTextField.isHidden = !enabled
        categoryTextField.isHidden = !enabled
        
        categoryTextField.isUserInteractionEnabled = enabled

        // Toggle buttons
        saveButton.isHidden = !enabled
        discardButton.isHidden = !enabled
        editButton.isHidden = enabled
    }
    
    func parseDate(from string: String?) -> Date? {
        guard let string = string else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd/yyyy"
        return formatter.date(from: string)
    }
    
    // Number of columns
    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 1
    }

    // Number of rows = number of categories
    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        return categories.count
    }

    // What each row displays
    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        return categories[row]
    }

    // What happens when a user picks a row
    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        categoryTextField.text = categories[row]
    }
    
    @objc func dismissCategoryPicker() {
        categoryTextField.resignFirstResponder()
    }
    
    func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    @IBAction func didTapAddAnotherReceipt(_ sender: UIButton) {
        if !saveButton.isHidden {
            // Still in edit mode — prompt to discard
            let alert = UIAlertController(title: "Discard Changes?",
                                          message: "You have unsaved changes. Do you want to discard them and scan another receipt?",
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Discard", style: .destructive, handler: { _ in
                self.didTapDiscardButton(UIButton())
                self.navigateToScanner()
            }))
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(alert, animated: true)
        } else {
            navigateToScanner()
        }
    }
    
    @IBAction func didTapViewHistory(_ sender: UIButton) {
        
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let splitVC = storyboard.instantiateViewController(withIdentifier: "SplitViewController") as? UISplitViewController {
            splitVC.modalPresentationStyle = .fullScreen
            self.present(splitVC, animated: true, completion: nil)
        }
        
        if !saveButton.isHidden {
            // User is in edit mode
            let alert = UIAlertController(title: "Discard Changes?",
                                          message: "You have unsaved changes. Do you want to discard them and view your receipt history?",
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Discard", style: .destructive, handler: { _ in
                self.didTapDiscardButton(UIButton())
                self.navigateToHistory()
            }))
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(alert, animated: true)
        } else {
            navigateToHistory()
        }
    }
    
    func navigateToScanner() {
        view.endEditing(true) // dismiss keyboard just in case

        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let historyVC = storyboard.instantiateViewController(withIdentifier: "ScanReceiptViewController") as? ScanReceiptViewController {
            self.navigationController?.pushViewController(historyVC, animated: true)
        }
    }
    
    func navigateToHistory() {
        view.endEditing(true) // dismiss keyboard just in case

        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        if let historyVC = storyboard.instantiateViewController(withIdentifier: "HistoryTableViewController") as? HistoryTableViewController {
            self.navigationController?.pushViewController(historyVC, animated: true)
        }
    }
}
