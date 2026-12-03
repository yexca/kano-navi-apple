extension CalendarPage {
    /// The merged page limited to `days`, as the service would list them: an
    /// event whose start date, or for a sale whose close date, is one of
    /// `days`, and an image whose period touches them. The nearest dates
    /// outside `days` are left unknown.
    func limited(to days: ClosedRange<JapanDate>) -> CalendarPage {
        let events = events.filter { $0.isListed(in: days) }
        return CalendarPage(
            events: events,
            scheduleImages: scheduleImages.filter { $0.touches(days) },
            dayCounts: dayCounts.filter { days.contains($0.key) },
            total: events.count, page: 1, pageSize: pageSize, totalPages: 1, hasNext: false,
            revision: revision)
    }
}

extension ScheduleEvent {
    /// The service's rule for listing an event in a range of Japan dates.
    fileprivate func isListed(in days: ClosedRange<JapanDate>) -> Bool {
        if days.contains(startsOn) { return true }
        guard eventType == "sale", let endsOn else { return false }
        return days.contains(endsOn)
    }
}

extension ScheduleAsset {
    /// The service's rule for showing an image with a range of Japan dates.
    fileprivate func touches(_ days: ClosedRange<JapanDate>) -> Bool {
        guard let periodStart, let periodEnd else { return false }
        return periodStart <= days.upperBound && periodEnd >= days.lowerBound
    }
}
