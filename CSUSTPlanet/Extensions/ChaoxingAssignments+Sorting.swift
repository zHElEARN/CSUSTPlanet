import CSUSTKit
import Foundation

extension Array where Element == ChaoxingHelper.Assignment {
    func actionableAssignmentsSortedByDeadline() -> Self {
        filter(\.needsAction).sorted {
            ($0.deadline ?? .distantFuture) < ($1.deadline ?? .distantFuture)
        }
    }

    /// 待处理作业按截止时间升序排列，其余作业保留接口顺序。
    func sortedByActionAndDeadline() -> Self {
        actionableAssignmentsSortedByDeadline() + filter { !$0.needsAction }
    }
}
