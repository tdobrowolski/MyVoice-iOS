//
//  ContentSizedTableView.swift
//  MyVoice
//
//  Created by Tobiasz Dobrowolski on 23/01/2021.
//

import UIKit

final class ContentSizedTableView: UITableView {
    override var contentSize: CGSize {
        didSet {
            guard contentSize.height != oldValue.height else { return }

            invalidateIntrinsicContentSize()
        }
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: contentSize.height)
    }
}
