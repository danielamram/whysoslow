import Testing
@testable import WhySoSlowCore

@Test func parsesNameWithSpacesAndParens() {
    let line = "  812   1  12.5 204800 /Applications/Google Chrome.app/Contents/Frameworks/X/Google Chrome Helper (Renderer)"
    let s = parsePs(line)
    #expect(s.count == 1)
    #expect(s[0].pid == 812)
    #expect(s[0].ppid == 1)
    #expect(s[0].cpuPercent == 12.5)
    #expect(s[0].rssBytes == 209_715_200)
    #expect(s[0].path == "/Applications/Google Chrome.app/Contents/Frameworks/X/Google Chrome Helper (Renderer)")
}

@Test func skipsMalformedLines() {
    let out = "\n   \n 12 1\nabc def ghi jkl mno\n 5 1 0.0 100 /usr/bin/x\n"
    let s = parsePs(out)
    #expect(s.map(\.pid) == [5])
}
