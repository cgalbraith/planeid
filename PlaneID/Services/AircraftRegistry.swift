import Foundation

/// Resolves ICAO24 hex codes to tail numbers via embedded lookup and HexDB.
actor AircraftRegistry {
    static let shared = AircraftRegistry()

  private let embedded: [String: String] = [
        "a12b34": "N123UA",
        "c0ffee": "N456DL",
        "abc123": "N789WN"
    ]

    private var cache: [String: String] = [:]

    func tailNumber(for icao24: String) async -> String? {
        let key = icao24.lowercased()

        if let cached = cache[key] {
            return cached
        }

        if let embedded = embedded[key] {
            cache[key] = embedded
            return embedded
        }

        if let remote = await fetchFromHexDB(icao24: key) {
            cache[key] = remote
            return remote
        }

        return nil
    }

    func enrich(_ aircraft: Aircraft) async -> Aircraft {
        var copy = aircraft
        if let tail = await tailNumber(for: aircraft.icao24) {
            copy.tailNumber = tail
        }
        return copy
    }

    func enrichAll(_ aircraft: [Aircraft]) async -> [Aircraft] {
        await withTaskGroup(of: Aircraft.self) { group in
            for plane in aircraft {
                group.addTask {
                    await self.enrich(plane)
                }
            }
            var results: [Aircraft] = []
            for await item in group {
                results.append(item)
            }
            return results
        }
    }

    private func fetchFromHexDB(icao24: String) async -> String? {
        guard let url = URL(string: "https://hexdb.io/api/v1/aircraft/\(icao24)") else {
            return nil
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            let decoded = try JSONDecoder().decode(HexDBResponse.self, from: data)
            let reg = decoded.registration?.trimmingCharacters(in: .whitespaces)
            guard let reg, !reg.isEmpty else { return nil }
            return reg
        } catch {
            return nil
        }
    }

    private struct HexDBResponse: Decodable {
        let registration: String?
    }
}
