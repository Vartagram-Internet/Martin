//
// Message+Reply.swift
//
// TigaseSwift
// Copyright (C) 2020 "Tigase, Inc." <office@tigase.com>
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published by
// the Free Software Foundation, either version 3 of the License,
// or (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. Look for COPYING file in the top folder.
// If not, see http://www.gnu.org/licenses/.
//

import Foundation

extension Message {
    
    public struct Reply {
        public let to: JID
        public let id: String
        
        public init(to: JID, id: String) {
            self.to = to
            self.id = id
        }
    }
    
    /// XEP-0461: Message Replies
    public var reply: Reply? {
        get {
            guard let replyEl = findChild(name: "reply", xmlns: "urn:xmpp:reply:0"),
                  let toStr = replyEl.getAttribute("to"),
                  let id = replyEl.getAttribute("id") else {
                return nil
            }
            guard let to = JID(toStr as String?) else {
                return nil
            }
            return Reply(to: to, id: id)
        }
        set {
            element.removeChildren(name: "reply", xmlns: "urn:xmpp:reply:0")
            if let reply = newValue {
                let replyEl = Element(name: "reply", xmlns: "urn:xmpp:reply:0")
                replyEl.setAttribute("to", value: reply.to.stringValue)
                replyEl.setAttribute("id", value: reply.id)
                element.addChild(replyEl)
            }
        }
    }
}

extension CapabilitiesModule.AdditionalFeatures {
    
    public static let messageReplies = CapabilitiesModule.AdditionalFeatures(rawValue: "urn:xmpp:reply:0")
    
}

extension ConversationProtocol {
    
    /// Create a reply message according to XEP-0461
    /// - Parameters:
    ///   - originalMessage: The message being replied to
    ///   - replyText: The reply text content
    ///   - fallbackBody: Optional fallback text for non-supporting clients
    /// - Returns: Message configured as a reply
    public func createReply(to originalMessage: Message, replyText: String, fallbackBody: String? = nil) -> Message {
        let message = createMessage()
        
        // Determine the correct ID to use for reply
        let replyToId: String
        if let originId = originalMessage.originId {
            // Use origin-id if available (XEP-0359)
            replyToId = originId
        } else if let messageId = originalMessage.id {
            // Fall back to message id
            replyToId = messageId
        } else {
            // Cannot create reply without an ID
            fatalError("Cannot create reply: original message has no ID")
        }
        
        // Determine the JID to reply to
        let replyToJid: JID
        if let from = originalMessage.from {
            replyToJid = from
        } else {
            // This shouldn't happen in normal circumstances
            fatalError("Cannot create reply: original message has no 'from' JID")
        }
        
        // Set up the reply element
        message.reply = Message.Reply(to: replyToJid, id: replyToId)
        
        // Set the message body
        if let fallbackBody = fallbackBody {
            message.body = fallbackBody + "\n" + replyText
            // Add fallback markup according to XEP-0428
            let fallbackEl = Element(name: "fallback", xmlns: "urn:xmpp:feature-fallback:0")
            fallbackEl.setAttribute("for", value: "urn:xmpp:reply:0")
            let bodyEl = Element(name: "body")
            bodyEl.setAttribute("start", value: "0")
            bodyEl.setAttribute("end", value: String(fallbackBody.count))
            fallbackEl.addChild(bodyEl)
            message.addChild(fallbackEl)
        } else {
            message.body = replyText
        }
        
        // Add standard message elements for better protocol compliance
        message.hints = [.store]
        message.isMarkable = true
        message.messageDelivery = .request
        message.chatState = .active
        
        return message
    }
}
