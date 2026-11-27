//
//  OrderTrackingSections.swift
//  FeatureChat
//
//  What tracking shows, as cards: the pickup code, the order, the lines at their final price and
//  the amounts, the payment, the receipt and the refunds. Shared by the buyer's and the merchant's
//  screens; the pickup code appears only when the buyer's screen asks for it.
//

import SwiftUI
import WaanguSharedUI

struct OrderTrackingSections: View {

    let tracking: OrderTracking
    /// `true` only in the buyer's private order detail.
    let showsPickupCode: Bool

    var body: some View {
        if showsPickupCode, let code = tracking.pickupCode, !code.isEmpty {
            PickupCodeCard(code: code, orderNumber: tracking.orderNumber)
        }

        BusinessCard(title: BusinessStrings.orderSection) {
            if let number = tracking.orderNumber { LabeledContent(BusinessStrings.orderNumber, value: number) }
            if let state = tracking.orderStatus { LabeledContent(BusinessStrings.orderState, value: state) }
            if let state = tracking.paymentStatus {
                LabeledContent(BusinessStrings.paymentState, value: BusinessStrings.paymentStatusLabel(state))
            }
            if let state = tracking.deliveryStatus { LabeledContent(BusinessStrings.deliveryState, value: state) }
            if let mode = tracking.fulfillmentMode { LabeledContent(BusinessStrings.fulfillment, value: mode) }
            if let date = tracking.readyForPickupAt { LabeledContent(BusinessStrings.readyForPickup, value: date) }
            if let date = tracking.pickedUpAt { LabeledContent(BusinessStrings.pickedUp, value: date) }
            if let date = tracking.cancelledAt { LabeledContent(BusinessStrings.cancelledOn, value: date) }
        }

        BusinessCard(title: tracking.lines.isEmpty ? nil : BusinessStrings.linesFinal) {
            ForEach(tracking.lines) { line in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(line.title.isEmpty ? line.productRef : line.title).lineLimit(2)
                        Text("× \(line.quantity)").font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let total = line.lineTotal, let currency = tracking.currency {
                        Text(PriceText.string(CatalogPrice(amount: total, currency: currency))).monospacedDigit()
                    }
                }
            }
            if !tracking.lines.isEmpty { Divider() }
            amountRow(BusinessStrings.subtotal, tracking.subtotal)
            amountRow(BusinessStrings.discount, tracking.discount)
            amountRow(BusinessStrings.tax, tracking.tax)
            // The total is Commerce's, as received.
            if let total = tracking.total {
                LabeledContent(BusinessStrings.totalAmount, value: PriceText.string(total)).font(.headline)
            }
        }

        if let payment = tracking.payment {
            BusinessCard(title: BusinessStrings.paymentIntent) { PaymentIntentRows(intent: payment) }
        }

        if let receipt = tracking.receiptNumber, !receipt.isEmpty {
            BusinessCard { LabeledContent(BusinessStrings.receipt, value: receipt) }
        }

        if !tracking.refunds.isEmpty {
            BusinessCard(title: BusinessStrings.refunds) {
                ForEach(tracking.refunds) { refund in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(refund.refundNumber).font(.headline)
                        if let amount = refund.amount { Text(PriceText.string(amount)) }
                        if let status = refund.status { Text(status).font(.footnote).foregroundStyle(.secondary) }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func amountRow(_ title: String, _ value: Decimal?) -> some View {
        if let value, let currency = tracking.currency {
            LabeledContent(title, value: PriceText.string(CatalogPrice(amount: value, currency: currency)))
        }
    }
}

/// The buyer's pickup code, first and large: the thing they show at the counter.
private struct PickupCodeCard: View {
    let code: String
    let orderNumber: String?

    var body: some View {
        VStack(spacing: 8) {
            Text(orderNumber.map { "\(BusinessStrings.pickupCode) · \($0)" } ?? BusinessStrings.pickupCode)
                .font(.footnote.weight(.medium))
                .foregroundStyle(ChatColors.primary)
            Text(code)
                .font(.system(size: 40, weight: .semibold, design: .rounded).monospacedDigit())
                .tracking(4)
                .foregroundStyle(ChatColors.primaryText)
                .textSelection(.enabled)
            Text(BusinessStrings.pickupCodeHint)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .padding(.horizontal, 16)
        .background(ChatColors.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
    }
}

struct PaymentIntentRows: View {
    let intent: PaymentIntent

    var body: some View {
        if let number = intent.intentNumber { LabeledContent(BusinessStrings.intentNumber, value: number) }
        if let status = intent.intentStatus {
            LabeledContent(BusinessStrings.intentStatus, value: BusinessStrings.intentStatusLabel(status))
        }
        if let amount = intent.amount { LabeledContent(BusinessStrings.intentAmount, value: PriceText.string(amount)) }
        if let expires = intent.expiresAt { LabeledContent(BusinessStrings.intentExpires, value: expires) }
    }
}
