import Foundation
import UIKit

final class CSVExporter {

    static func generateCSV(transactions: [Transaction]) -> String {
        var csv = "Date,Type,Category,Amount,Account,Note\n"
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        for tx in transactions.sorted(by: { $0.date > $1.date }) {
            let dateStr = dateFormatter.string(from: tx.date)
            let account: String
            if tx.type == .transfer {
                account = "\(tx.fromAccount ?? "") → \(tx.toAccount ?? "")"
            } else {
                account = tx.account ?? ""
            }
            let note = tx.note.replacingOccurrences(of: ",", with: ";")
            csv += "\(dateStr),\(tx.type.rawValue),\(tx.category),\(tx.amount),\(account),\(note)\n"
        }
        return csv
    }

    static func share(csv: String, filename: String, from viewController: UIViewController? = nil) {
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try? csv.write(to: tempURL, atomically: true, encoding: .utf8)

        let activityVC = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)

        if let vc = viewController ?? UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow })?.rootViewController {
            vc.present(activityVC, animated: true)
        }
    }
}
