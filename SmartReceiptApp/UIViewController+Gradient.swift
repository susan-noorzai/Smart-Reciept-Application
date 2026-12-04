//
//  UIViewController+Gradient.swift
//  SmartReceiptApp
//
//  Created by Chelsea Carter on 5/7/25.
//
import UIKit

extension UIViewController {
    func addGradientBackground() {
        let gradient = CAGradientLayer()
        gradient.frame = view.bounds
        gradient.colors = [
            UIColor.systemBlue.withAlphaComponent(0.1).cgColor,
            UIColor.white.cgColor
        ]
        view.layer.insertSublayer(gradient, at: 0)
    }
}
