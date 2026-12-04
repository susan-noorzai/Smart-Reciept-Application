//
//  HomeViewController.swift
//  SmartReceiptApp
//
//  Created by Chelsea Carter on 4/28/25.
//

import UIKit

class HomeViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        addGradientBackground()
    }
    
    @IBAction func didTapScanReceipt(_ sender: UIButton) {
        if let tabBarVC = storyboard?.instantiateViewController(withIdentifier: "TabBarController") as? UITabBarController,
           let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let sceneDelegate = windowScene.delegate as? UIWindowSceneDelegate,
           let window = sceneDelegate.window {
            
            tabBarVC.selectedIndex = 0 // Index for Scan tab
            window?.rootViewController = tabBarVC
            window?.makeKeyAndVisible()
        }
    }

    @IBAction func didTapViewHistory(_ sender: UIButton) {
        if let tabBarVC = storyboard?.instantiateViewController(withIdentifier: "TabBarController") as? UITabBarController,
           let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let sceneDelegate = windowScene.delegate as? UIWindowSceneDelegate,
           let window = sceneDelegate.window {
            
            tabBarVC.selectedIndex = 1 // Index for History tab
            window?.rootViewController = tabBarVC
            window?.makeKeyAndVisible()
        }
    }
}
