"
I suspend the process that signals me, as a debugger does with the process of an unhandled error. An example signals me in an ensure: block that runs while the process terminates, without opening a debugger.
"
Class {
	#name : #GtBackgroundProcessSuspendingUnhandledException,
	#superclass : #UnhandledException,
	#category : #'GToolkit-Notifications-Examples-Process'
}

{ #category : #handling }
GtBackgroundProcessSuspendingUnhandledException >> defaultAction [
	Processor activeProcess suspend
]
