import Foundation

/// Generates an Apple Configuration Profile (.mobileconfig) for connecting iPhone/iPad/Mac
/// to a WPA2/WPA3-Enterprise (802.1X) Wi-Fi network using Username & Password.
enum WifiProfileGenerator {
    static func createEnterpriseProfileURL(
        ssid: String,
        username: String,
        password: String,
        eapMethod: EAPMethod
    ) throws -> URL {
        let profileUUID = UUID().uuidString
        let wifiUUID = UUID().uuidString
        let safeSSID = escapeXML(ssid)
        let safeUser = escapeXML(username)
        let safePass = escapeXML(password)
        let safeFileName = ssid.replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "/", with: "-")

        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>PayloadContent</key>
            <array>
                <dict>
                    <key>AutoJoin</key>
                    <true/>
                    <key>EAPClientConfiguration</key>
                    <dict>
                        <key>AcceptEAPTypes</key>
                        <array>
                            <integer>\(eapMethod.eapTypeCode)</integer>
                        </array>
                        <key>TTLSInnerAuthentication</key>
                        <string>MSCHAPv2</string>
                        <key>UserName</key>
                        <string>\(safeUser)</string>
                        <key>UserPassword</key>
                        <string>\(safePass)</string>
                    </dict>
                    <key>EncryptionType</key>
                    <string>WPA2</string>
                    <key>HIDDEN_NETWORK</key>
                    <false/>
                    <key>PayloadDescription</key>
                    <string>802.1X Enterprise Wi-Fi profile for \(safeSSID)</string>
                    <key>PayloadDisplayName</key>
                    <string>Wi-Fi (\(safeSSID))</string>
                    <key>PayloadIdentifier</key>
                    <string>com.phibui.BE7000Cafe.wifi.\(wifiUUID)</string>
                    <key>PayloadType</key>
                    <string>com.apple.wifi.managed</string>
                    <key>PayloadUUID</key>
                    <string>\(wifiUUID)</string>
                    <key>PayloadVersion</key>
                    <integer>1</integer>
                    <key>SSID_STR</key>
                    <string>\(safeSSID)</string>
                </dict>
            </array>
            <key>PayloadDescription</key>
            <string>Kết nối Wi-Fi bằng tài khoản \(safeUser) do BE7000 Cafe tạo.</string>
            <key>PayloadDisplayName</key>
            <string>BE7000 Wi-Fi • \(safeSSID)</string>
            <key>PayloadIdentifier</key>
            <string>com.phibui.BE7000Cafe.profile.\(profileUUID)</string>
            <key>PayloadOrganization</key>
            <string>BE7000 Cafe</string>
            <key>PayloadRemovalDisallowed</key>
            <false/>
            <key>PayloadType</key>
            <string>Configuration</string>
            <key>PayloadUUID</key>
            <string>\(profileUUID)</string>
            <key>PayloadVersion</key>
            <integer>1</integer>
        </dict>
        </plist>
        """

        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("BE7000_\(safeFileName)_\(username).mobileconfig")
        try plist.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }

    private static func escapeXML(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}
