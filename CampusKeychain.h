#pragma once
#include <QString>
#include <QByteArray>
#include <Security/Security.h>

// A single opt-in, local generic password. Never query the old app's entries.
namespace CampusKeychain {
class Query {
public:
    CFMutableDictionaryRef dict;
    Query() : dict(CFDictionaryCreateMutable(nullptr, 0,
                &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks)) {
        CFDictionarySetValue(dict, kSecClass, kSecClassGenericPassword);
        CFDictionarySetValue(dict, kSecAttrService, CFSTR("local.shawn.JLUCampus.credential.v1"));
        CFDictionarySetValue(dict, kSecAttrAccount, CFSTR("campus-session"));
        CFDictionarySetValue(dict, kSecAttrSynchronizable, kCFBooleanFalse);
    }
    Query(const Query &) = delete;
    Query &operator=(const Query &) = delete;
    ~Query() { CFRelease(dict); }
};

inline OSStatus forget() {
    Query q;
    OSStatus result = SecItemDelete(q.dict);
    return result == errSecItemNotFound ? errSecSuccess : result;
}
inline OSStatus save(const QString &account, const QString &password) {
    if (account.isEmpty() || password.isEmpty()) return errSecParam;
    Query q;
    QByteArray bytes = account.toUtf8() + char(0) + password.toUtf8();
    CFDataRef value = CFDataCreate(nullptr, reinterpret_cast<const UInt8 *>(bytes.constData()), bytes.size());
    bytes.fill(0);
    if (!value) return errSecAllocate;
    CFMutableDictionaryRef changes = CFDictionaryCreateMutable(nullptr, 0,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFDictionarySetValue(changes, kSecValueData, value);
    OSStatus status = SecItemUpdate(q.dict, changes);
    if (status == errSecItemNotFound) {
        CFDictionarySetValue(q.dict, kSecValueData, value);
        status = SecItemAdd(q.dict, nullptr);
    }
    CFRelease(changes);
    CFRelease(value);
    return status;
}
inline QString read(const QString &account) {
    if (account.isEmpty()) return {};
    Query q;
    CFDictionarySetValue(q.dict, kSecReturnData, kCFBooleanTrue);
    CFDictionarySetValue(q.dict, kSecMatchLimit, kSecMatchLimitOne);
    CFTypeRef result = nullptr;
    if (SecItemCopyMatching(q.dict, &result) != errSecSuccess || !result) return {};
    QString password;
    if (CFGetTypeID(result) == CFDataGetTypeID()) {
        const auto data = static_cast<CFDataRef>(result);
        QByteArray bytes(reinterpret_cast<const char *>(CFDataGetBytePtr(data)), CFDataGetLength(data));
        const auto prefix = account.toUtf8() + char(0);
        if (bytes.startsWith(prefix)) password = QString::fromUtf8(bytes.constData()+prefix.size(), bytes.size()-prefix.size());
        bytes.fill(0);
    }
    CFRelease(result);
    return password;
}
}
