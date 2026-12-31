import SwiftUI

struct SmallWidget: WidgetView {
  let entry: Entry

  var body: some View {
    switch entry.status {
    case let .pill(todayPillNumber, alreadyTaken):
      VStack {
        HStack(alignment: .top) {
          VStack(spacing: 0) {
            Text(weekday)
              .foregroundColor(.mainText)
              .font(.system(size: 12))
              .fontWeight(.medium)

            Text("\(day)")
              .foregroundColor(.black)
              .font(.system(size: 36))
              .fontWeight(.regular)
          }

          Spacer()

          Image("pilll-widget-icon")
            .frame(width: 14, height: 16)
        }

        Spacer()

        if let todayPillNumber = todayPillNumber {
          HStack {
            HStack(spacing: 6) {
              Divider()
                .frame(width: 4)
                .overlay(Color.primary)
                .cornerRadius(2)

              VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayTodayPillNumber(todayPillNumber: todayPillNumber))
                  .foregroundColor(.mainText)
                  .font(.system(size: 15))
                  .fontWeight(.semibold)
                  .lineLimit(1)
                  // 長い訳を 1 行に収めるため縮める。0.5 は約 8pt になり、読める下限として選んだ
                  .minimumScaleFactor(0.5)

                if alreadyTaken, let alreadyTakenLabel = entry.alreadyTakenLabel {
                  Text(alreadyTakenLabel)
                    .foregroundColor(.mainText)
                    .font(.system(size: 12))
                    .fontWeight(.medium)
                    .lineLimit(1)
                    // 長い訳を 1 行に収めるため縮める。0.6 は約 7pt になり、読める下限として選んだ
                    .minimumScaleFactor(0.6)
                }
              }
            }

            Spacer()

            if alreadyTaken {
              Image("check-icon-on")
                .frame(width: 32, height: 32)
                .shadow(color: Color(red: 78 / 255, green: 98 / 255, blue: 135 / 255, opacity: 0.4), radius: 5, x: 0, y: 2)
            }
          }
          .frame(maxHeight: 40)
        } else {
          HStack {
            HStack(spacing: 6) {
              Divider()
                .frame(width: 4)
                .overlay(Color(red: 190 / 255, green: 192 / 255, blue: 194 / 255))
                .cornerRadius(2)

              VStack(alignment: .leading, spacing: 2) {
                Text("シートがありません")
                  .foregroundColor(.orange)
                  .font(.system(size: 12))
                  .fontWeight(.medium)
                  .background(Color(red: 230 / 255, green: 94 / 255, blue: 90 / 255, opacity: 0.1))
              }
            }

            Spacer()
          }
          .frame(maxHeight: 40)
        }
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 15)
      .background(Color.white)
    case .userIsNotPremiumOrTrial:
      VStack {
        HStack {
          Spacer()
          Image("pilll-widget-icon")
            .frame(width: 14, height: 16, alignment: .topTrailing)
            .padding(.horizontal, 8)
        }
        Spacer()
        Text("プレミアムユーザーのみご利用できます")
          .foregroundColor(.gray)

        Spacer()
      }
      .padding(.horizontal, 8)
      .padding(.vertical, 15)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Color.white)
    }
  }
}

