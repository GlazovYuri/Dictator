import Foundation
import HarnessCore
import LoomCore

@MainActor
final class SecretsLoomPage: DictatorLoomPage {
    let screenID = "secrets"

    private let controller: HarnessController
    private let invalidate: () -> Void
    private let confirmRemove: @MainActor (String, HarnessController) -> Void

    private var restoredActiveRequest: String?
    private var restoredRequestDraft: String?
    private var restoredNewName: String?
    private var restoredNewValue: String?

    init(
        controller: HarnessController,
        invalidate: @escaping () -> Void,
        confirmRemove: @MainActor @escaping (String, HarnessController) -> Void = SecretsSettingsPage.confirmRemove
    ) {
        self.controller = controller
        self.invalidate = invalidate
        self.confirmRemove = confirmRemove
    }

    func makeState() -> [String: Value] {
        let requests: [Value] = controller.secretRequests.map { request in
            .record([
                "name": .string(request.name),
                "detail": .string(Self.requestDetail(for: request))
            ])
        }

        let stored: [Value] = controller.secretNames.map { name in
            .record([
                "name": .string(name)
            ])
        }

        var state: [String: Value] = [
            "requests": .list(requests),
            "stored": .list(stored)
        ]

        if let restoredActiveRequest {
            state["activeRequest"] = .string(restoredActiveRequest)
            self.restoredActiveRequest = nil
        }
        if let restoredRequestDraft {
            state["requestDraft"] = .string(restoredRequestDraft)
            self.restoredRequestDraft = nil
        }
        if let restoredNewName {
            state["newName"] = .string(restoredNewName)
            self.restoredNewName = nil
        }
        if let restoredNewValue {
            state["newValue"] = .string(restoredNewValue)
            self.restoredNewValue = nil
        }

        return state
    }

    func handle(event: String, args: [Value]) {
        switch event {
        case "saveRequest":
            guard let name = args.first?.asString, !name.isEmpty,
                  let value = args.dropFirst().first?.asString, !value.isEmpty else { return }
            if !controller.saveSecret(name: name, value: value) {
                restoredActiveRequest = name
                restoredRequestDraft = value
            }
            invalidate()

        case "declineRequest":
            guard let name = args.first?.asString, !name.isEmpty else { return }
            controller.dismissSecretRequest(name)
            invalidate()

        case "removeSecret":
            guard let name = args.first?.asString, !name.isEmpty else { return }
            confirmRemove(name, controller)

        case "addSecret":
            guard let rawName = args.first?.asString,
                  let value = args.dropFirst().first?.asString else { return }
            let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, !value.isEmpty else { return }
            if !controller.saveSecret(name: name, value: value) {
                restoredNewName = name
                restoredNewValue = value
            }
            invalidate()

        default:
            break
        }
    }

    private static func requestDetail(for request: SecretRequest) -> String {
        [request.reason, request.requestedAt.formatted(.relative(presentation: .named))]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }
}
