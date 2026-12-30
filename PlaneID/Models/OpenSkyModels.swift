import Foundation

/// OpenSky state vectors may encode fields as numbers, strings, Booleans, or null.
enum OpenSkyValue: Decodable, Sendable {
    case double(Double)
    case string(String)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .double(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else {
            self = .null
        }
    }

    var doubleValue: Double? {
        switch self {
        case .double(let value):
            return value
        case .string(let value):
            return Double(value)
        case .bool:
            return nil
        case .null:
            return nil
        }
    }

    var stringValue: String? {
        switch self {
        case .string(let value):
            return value.trimmingCharacters(in: .whitespaces)
        case .double(let value):
            return String(value)
        case .bool(let value):
            return String(value)
        case .null:
            return nil
        }
    }

    var boolValue: Bool? {
        switch self {
        case .double(let value):
            return value != 0
        case .string(let value):
            let lower = value.lowercased()
            if lower == "true" || lower == "1" { return true }
            if lower == "false" || lower == "0" { return false }
            return nil
        case .bool(let value):
            return value
        case .null:
            return nil
        }
    }
}

struct OpenSkyStateResponse: Decodable, Sendable {
    let time: Int?
    let states: [[OpenSkyValue]]?
}
