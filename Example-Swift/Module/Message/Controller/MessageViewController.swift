//
//  MessageViewController.swift
//  SwiftDemo
//
//  Created by Anthony on 2017/12/29.
//  Copyright © 2017年 Anthony. All rights reserved.
//

import UIKit

class MessageViewController: UIViewController {
//    private weak var myLabel1:UILabel!
//    private weak var myLabel2:UILabel!
//    private weak var myLabel3:UILabel!
//    private weak var myLabel4:UILabel!
//    private weak var myLabel5:UILabel!
//    private weak var myLabel6:UILabel!
//
//    var buttonColor: UIColor {
//        return UIColor(named: "buttonColor")!
//    }
//
//    var labelColor: UIColor {
//        return UIColor(named: "labelColor")!
//    }
//
//    var textFieldColor: UIColor {
//        return UIColor(named: "textFieldColor")!
//    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = UIColor.gray
        // [EN] The Remote Config demo (Firebase SDK with a bundled GoogleService-Info.plist, else the fake server); on the Message tab (the third), as new
        //      demo entries never go on the first one (docs/instructions/examples.md). It replaces the window's root for the rest of the run.
        // [CN] Remote Config 演示（打包了 GoogleService-Info.plist 时为 Firebase SDK，否则为 fake 服务器）；放在“消息” Tab（第三个），新的演示入口
        //      从不放在第一个 Tab（docs/instructions/examples.md）。它在本次运行余下的时间里替换 window 的根控制器。
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Remote Config", primaryAction: UIAction { [weak self] _ in
            guard let window = self?.view.window else { return }
            CYLRemoteConfigDemo.start(in: window)
        })
    }
}
