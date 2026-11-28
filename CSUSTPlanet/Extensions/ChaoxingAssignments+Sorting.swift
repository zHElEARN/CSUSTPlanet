import CSUSTKit
import Foundation

extension Array where Element == ChaoxingHelper.Assignment {
    /// 待处理作业按截止时间升序排列，其余作业保留接口顺序。
    func sortedByActionAndDeadline() -> Self {
        let actionableAssignments = filter(\.needsAction).sorted {
            ($0.deadline ?? .distantFuture) < ($1.deadline ?? .distantFuture)
        }
        let otherAssignments = filter { !$0.needsAction }
        return actionableAssignments + otherAssignments
    }
}
