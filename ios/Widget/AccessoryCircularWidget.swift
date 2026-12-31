import SwiftUI
import Foundation

struct AccessoryCircularWidget: WidgetView {
  let entry: Entry

  var body: some View {
    if #available(iOSApplicationExtension 16.0, *) {
      Group {
        switch entry.status {
        case let .pill(todayPillNumber, alreadyTaken):
          VStack(spacing: 4) {
            Image("pilll-widget-icon")

            if let todayPillNumber {
              if alreadyTaken {
                Image("check-icon-on")
                  .resizable()
                  .frame(width: 18, height: 18)
              } else {
                Text(entry.displayTodayPillNumber(todayPillNumber: todayPillNumber))
                  .bold()
                  .lineLimit(1)
                  // 長い訳を丸の中に収めるため縮める。0.5 は基準の文字サイズ (17pt) で約 8pt になり、読める下限として選んだ
                  .minimumScaleFactor(0.5)
              }
            }
          }
        case .userIsNotPremiumOrTrial:
          VStack(spacing: 4) {
            Image("pilll-widget-icon")

            Image(systemName: "xmark")
              .font(.system(size: 13))
              .bold()
          }
        }
      }          
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Color.black, in: Circle())
    }
  }
}

