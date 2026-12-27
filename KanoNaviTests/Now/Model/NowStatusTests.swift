import KanoNaviCore
import Testing

@testable import KanoNavi

@MainActor
struct NowStatusTests {
    @Test(
        arguments: [
            (DashboardPhase.idle, nil),
            (.loading, nil),
            (.refreshing, nil),
            (.failed(.offline), NowStatus.offline),
            (.failed(.unreachable), .unreachable),
            (.failed(.http(status: 503)), .serverError(status: 503)),
            (.failed(.decoding("bad")), .unreadable),
            (.failed(.incompatible), .serviceNeedsUpdate),
            (.failed(.cancelled), nil),
        ] as [(DashboardPhase, NowStatus?)])
    func phaseMapsToStatus(phase: DashboardPhase, expected: NowStatus?) {
        #expect(NowStatus(phase: phase, isIncompatible: false) == expected)
    }

    @Test(arguments: [DashboardPhase.idle, .refreshing, .failed(.offline)])
    func incompatibleServiceWinsOverThePhase(phase: DashboardPhase) {
        #expect(NowStatus(phase: phase, isIncompatible: true) == .serviceNeedsUpdate)
    }

    /// Now offers another server only when the server is what failed.
    @Test(
        arguments: [
            (.unreachable, true), (.serverError(status: 503), true), (.unreadable, true),
            (.offline, false), (.serviceNeedsUpdate, false),
        ] as [(NowStatus, Bool)])
    func onlyAServersFailureIsAServerProblem(status: NowStatus, expected: Bool) {
        #expect(status.isServerProblem == expected)
    }
}
