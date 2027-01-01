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
                // 番号の書式の訳が長い言語では、省略記号で番号まで消えるため、丸に収まらない時は番号だけを出す
                ViewThatFits(in: .horizontal) {
                  Text(entry.displayTodayPillNumber(todayPillNumber: todayPillNumber))
                    .bold()
                    .lineLimit(1)
                  Text("\(todayPillNumber)")
                    .bold()
                }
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

