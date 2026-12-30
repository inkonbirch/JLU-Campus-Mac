#pragma once
#include <stdbool.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct CampusSession CampusSession;
typedef void (*CampusOnline)(void *, const char *);
CampusSession *campusCreate(const char *account, const char *password, const char *mac);
// Run on one worker. Only campusStop may be called concurrently.
int campusRun(CampusSession *, void *context, CampusOnline online);
void campusStop(CampusSession *);
void campusFree(CampusSession *);

// The system functions below run on the main thread.
const char *campusRoute(void);
const char *campusMAC(void);
const char *campusAdapters(void);
typedef void (*PowerChange)(void *, int);
void powerStart(void *context, PowerChange onChange);
void powerEnd(void);
bool powerAC(void);
bool powerKeep(bool enable);
bool menuOnly(bool enable);
void bringForward(void);
int launchState(void);
bool launchSet(bool enable);
void launchSettings(void);
#ifdef __cplusplus
}
#endif
