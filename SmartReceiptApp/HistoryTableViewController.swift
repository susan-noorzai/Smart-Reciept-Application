//
//  HistoryTableViewController.swift
//  SmartReceiptApp
//
//  Created by Chelsea Carter on 4/30/25.
//

import CoreData
import UIKit

class HistoryTableViewController: UITableViewController {

    var receipts: [Receipt] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        addGradientBackground()
        self.title = "View History"
        fetchReceipts()
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let receipt = receipts[indexPath.row]

        if let splitVC = self.splitViewController,
           let detailNav = splitVC.viewControllers.last as? UINavigationController,
           let detailVC = detailNav.topViewController as? ReceiptDetailViewController {

            detailVC.receipt = receipt
            detailVC.loadViewIfNeeded()
            detailVC.displayReceipt()
        }

        tableView.deselectRow(at: indexPath, animated: true) // 👈 clears highlight
    }
    
    override func shouldPerformSegue(withIdentifier identifier: String, sender: Any?) -> Bool {
        if identifier == "showReceiptDetail", self.splitViewController != nil {
            // We're in split view — skip segue, use manual update
            return false
        }
        return true
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showReceiptDetail",
           let detailVC = segue.destination as? ReceiptDetailViewController,
           let indexPath = tableView.indexPathForSelectedRow {
            detailVC.receipt = receipts[indexPath.row]
        }
    }

    func fetchReceipts() {
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return }
        let context = appDelegate.persistentContainer.viewContext
        let fetchRequest: NSFetchRequest<Receipt> = Receipt.fetchRequest()

        // 🔽 Sort by date descending (most recent first)
        let sortDescriptor = NSSortDescriptor(key: "date", ascending: false)
        fetchRequest.sortDescriptors = [sortDescriptor]

        do {
            receipts = try context.fetch(fetchRequest)
            tableView.reloadData()
        } catch {
            print("❌ Failed to fetch receipts: \(error)")
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return receipts.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "receiptCell", for: indexPath)

        let receipt = receipts[indexPath.row]
        let vendor = receipt.vendor ?? "Unknown Vendor"
        
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        let dateString = receipt.date != nil ? dateFormatter.string(from: receipt.date!) : "No Date"

        cell.textLabel?.text = "\(vendor) - \(dateString)"
        return cell
    }
    
    override func tableView(_ tableView: UITableView,
                            commit editingStyle: UITableViewCell.EditingStyle,
                            forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let receiptToDelete = receipts[indexPath.row]

            // Delete from Core Data
            if let context = receiptToDelete.managedObjectContext {
                context.delete(receiptToDelete)

                do {
                    try context.save()
                    receipts.remove(at: indexPath.row)
                    tableView.deleteRows(at: [indexPath], with: .automatic)
                } catch {
                    print("❌ Failed to delete receipt: \(error)")
                }
            }
        }
    }
    
    override func tableView(_ tableView: UITableView,
                            titleForDeleteConfirmationButtonForRowAt indexPath: IndexPath) -> String? {
        return "Remove"
    }
}
