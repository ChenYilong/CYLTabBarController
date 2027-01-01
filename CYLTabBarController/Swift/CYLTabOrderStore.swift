//
//  CYLTabOrderStore.swift
//  CYLTabBarController
//
//  Copyright © 2026 https://github.com/ChenYilong . All rights reserved.
//

import Foundation

/**
 [EN] The saved tab order: a JSON text of identifiers under a key, in `UserDefaults` unless a reader and a writer are given.
      With a nil or empty key the library stores and reads nothing.
 [CN] 保存的 Tab 顺序：以某个 key 保存标识的 JSON 文本，未指定读写方法时使用 `UserDefaults`。key 为 nil 或空时库不存也不读。
 */
struct CYLTabOrderStore {
    var read: (String) -> Any? = { UserDefaults.standard.object(forKey: $0) }
    /// [EN] A nil value removes the key. [CN] 值为 nil 时删除该 key。
    var write: (String, String?) -> Void = { UserDefaults.standard.set($1, forKey: $0) }

    /// [EN] The stored JSON value, or nil when there is none or it is not JSON; `CYLTabOrder.decode` judges it.
    /// [CN] 保存的 JSON 值；没有或不是 JSON 时为 nil，由 `CYLTabOrder.decode` 判断其内容。
    func savedOrder(forKey key: String?) -> Any? {
        guard let key, !key.isEmpty, let text = read(key) as? String else { return nil }
        return try? JSONSerialization.jsonObject(with: Data(text.utf8), options: .fragmentsAllowed)
    }

    /// [EN] Saves `order`; nil clears the saved order. [CN] 保存 `order`；nil 表示清除。
    func save(_ order: [String]?, forKey key: String?) {
        guard let key, !key.isEmpty else { return }
        guard let order else {
            write(key, nil)
            return
        }
        guard let data = try? JSONEncoder().encode(order), let text = String(data: data, encoding: .utf8) else { return }
        write(key, text)
    }
}
