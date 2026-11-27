//
//  PriceText.swift
//  FeatureChat
//
//  Shows a price with its currency, as Commerce gave them.
//

import Foundation

enum PriceText {

    /// The amount with its currency code, e.g. `2 500 BIF`. The code is shown as received: the
    /// client does not guess a symbol or a number of decimals for it.
    static func string(_ price: CatalogPrice) -> String {
        let number = price.amount.formatted(.number.grouping(.automatic).precision(.fractionLength(0...4)))
        return "\(number) \(price.currency)"
    }
}
