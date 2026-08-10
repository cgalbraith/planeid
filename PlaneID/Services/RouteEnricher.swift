import Foundation

/// Enriches aircraft with origin/destination route data from adsb.lol and embedded fallbacks.
actor RouteEnricher {
    static let shared = RouteEnricher()

    private let embedded: [String: (origin: String, destination: String)] = [
        "ual123": ("SFO", "JFK"),
        "dal456": ("ATL", "LAX"),
        "swa789": ("OAK", "SAN")
    ]

    private var cache: [String: (origin: String, destination: String)] = [:]

    func enrich(_ aircraft: Aircraft) async -> Aircraft {
        guard let callsign = aircraft.callsign?.trimmingCharacters(in: .whitespaces).uppercased(),
              !callsign.isEmpty else {
            return aircraft
        }

        if let cached = cache[callsign] {
            var copy = aircraft
            copy.origin = cached.origin
            copy.destination = cached.destination
            return copy
        }

        if let embedded = embedded[callsign.lowercased()] {
            cache[callsign] = embedded
            var copy = aircraft
            copy.origin = embedded.origin
            copy.destination = embedded.destination
            return copy
        }

        if let route = await fetchRoute(callsign: callsign) {
            cache[callsign] = route
            var copy = aircraft
            copy.origin = route.origin
            copy.destination = route.destination
            return copy
        }

        return aircraft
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

    private func fetchRoute(callsign: String) async -> (origin: String, destination: String)? {
        guard let url = URL(string: "https://api.adsb.lol/v2/callsign/\(callsign)") else {
            return nil
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return nil
            }
            let decoded = try JSONDecoder().decode(AdsbLolResponse.self, from: data)
            guard let ac = decoded.ac?.first else { return nil }

            let origin = ac.from?.trimmingCharacters(in: .whitespaces) ?? ""
            let destination = ac.to?.trimmingCharacters(in: .whitespaces) ?? ""
            guard !origin.isEmpty, !destination.isEmpty else { return nil }
            return (origin, destination)
        } catch {
            return nil
        }
    }

    private struct AdsbLolResponse: Decodable {
        let ac: [AdsbAircraft]?
    }

    private struct AdsbAircraft: Decodable {
        let from: String?
        let to: String?
    }
}
