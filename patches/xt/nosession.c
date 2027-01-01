/*
 * A stand-in for libSM and libICE, which add 57 kb to every Xt program.
 *
 * Xt uses them to talk to the session manager of a desktop (save your state, the
 * user logs out).  Here the connection always fails, as it does for the real
 * library when there is no session manager, and the other functions are never
 * reached.  Programs are closed through WM_DELETE_WINDOW as always.
 */
#include <string.h>
#include <X11/SM/SMlib.h>

SmcConn SmcOpenConnection(char *ids, SmPointer context, int major, int minor,
	unsigned long mask, SmcCallbacks *callbacks, const char *previous,
	char **client_id, int error_length, char *error)
{
    if (client_id)
	*client_id = NULL;
    if (error && error_length > 0) {
	strncpy(error, "no session support", error_length);
	error[error_length - 1] = '\0';
    }
    return NULL;
}

SmcCloseStatus SmcCloseConnection(SmcConn c, int count, char **reasons)
{
    return SmcClosedNow;
}

void SmcModifyCallbacks(SmcConn c, unsigned long mask, SmcCallbacks *callbacks) { }
void SmcSetProperties(SmcConn c, int n, SmProp **props) { }
void SmcDeleteProperties(SmcConn c, int n, char **names) { }
void SmcInteractDone(SmcConn c, Bool cancel) { }
void SmcSaveYourselfDone(SmcConn c, Bool success) { }
char *SmcClientID(SmcConn c) { return NULL; }
IceConn SmcGetIceConnection(SmcConn c) { return NULL; }

Status SmcInteractRequest(SmcConn c, int type, SmcInteractProc proc, SmPointer data)
{
    return 0;
}

Status SmcRequestSaveYourselfPhase2(SmcConn c, SmcSaveYourselfPhase2Proc proc,
	SmPointer data)
{
    return 0;
}

int IceConnectionNumber(IceConn c) { return -1; }

IceProcessMessagesStatus IceProcessMessages(IceConn c, IceReplyWaitInfo *wait, Bool *ready)
{
    return IceProcessMessagesIOError;
}
