"
I am the notification of a {{gtClass:GtBackgroundProcessExecution}}, shown while its process lives. I remove myself when the process ends. I am removed by my close button, Clear all, or closing the window that shows me: that terminates the process, unless a debugger shows it, which then terminates it.
"
Class {
	#name : #GtNotificationBackgroundProcess,
	#superclass : #GtNotificationEvent,
	#instVars : [
		'execution',
		'hasRemainingNotifications'
	],
	#category : #'GToolkit-Notifications-Process'
}

{ #category : #'instance creation' }
GtNotificationBackgroundProcess class >> execution: anExecution [
	^ self new execution: anExecution
]

{ #category : #'api - notification' }
GtNotificationBackgroundProcess >> addedTo: aGtNotifications [
	"The process may end before I am added; I am then removed at once"
	super addedTo: aGtNotifications.
	execution hasEnded ifTrue: [ self requestRemoval ]
]

{ #category : #'api - accessing' }
GtNotificationBackgroundProcess >> elementClass [
	^ GtNotificationBackgroundProcessElement
]

{ #category : #accessing }
GtNotificationBackgroundProcess >> execution [
	<return: #GtBackgroundProcessExecution>
	^ execution
]

{ #category : #accessing }
GtNotificationBackgroundProcess >> execution: anExecution [
	execution := anExecution.
	execution announcer weak
		when: GtBackgroundProcessExecutionEnded
		send: #onExecutionEnded:
		to: self
]

{ #category : #initialization }
GtNotificationBackgroundProcess >> initialize [
	super initialize.
	hasRemainingNotifications := false
]

{ #category : #'api - accessing' }
GtNotificationBackgroundProcess >> message [
	^ execution label
]

{ #category : #'private - announcement handling' }
GtNotificationBackgroundProcess >> onExecutionEnded: anAnnouncement [
	execution announcer unsubscribe: self.
	self requestRemoval
]

{ #category : #'api - hooks' }
GtNotificationBackgroundProcess >> removedFrom: aGtNotifications [
	"I am removed inside the critical section of aGtNotifications: the unwind blocks of the process must not run in it"
	super removedFrom: aGtNotifications.
	hasRemainingNotifications := aGtNotifications size > 0.
	execution announcer unsubscribe: self.
	execution terminateInAnotherProcess
]

{ #category : #'api - accessing' }
GtNotificationBackgroundProcess >> shouldHideNotificationsOnRemoval [
	"The notifications close only when I was the last one: they may show other processes"
	^ super shouldHideNotificationsOnRemoval and: [ hasRemainingNotifications not ]
]
