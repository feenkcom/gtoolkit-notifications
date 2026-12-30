"
I run a block in a background process of my own, at {{gtMethod:ProcessorScheduler>>userBackgroundPriority}} by default. I do not catch errors: an unhandled error opens a live debugger on my process.
Start me with a notification ({{gtClass:GtNotificationBackgroundProcess}}): it opens the notifications, shows my process while it lives, also while a debugger shows it, and has Debug and Terminate buttons:

	(GtBackgroundProcessExecution block: [ 10 seconds wait ])
		label: 'Ten seconds';
		startWithNotificationIn: anElement

{{gtMethod:GtBackgroundProcessExecution>>debug}} interrupts my process with a {{gtClass:GtBackgroundProcessDebugInterruption}}, only where that is safe ({{gtMethod:GtBackgroundProcessExecution>>canDebug}}). My state ({{gtMethod:GtBackgroundProcessExecution>>stateDescription}}) is read from my process: not started, starting, running, waiting, suspended in a debugger, terminating or ended.
I am the error handler of my process ({{gtMethod:GtBackgroundProcessExecution>>handleError:}}), so that I know when a debugger suspended it. While a debugger shows my process, the debugger terminates it: {{gtMethod:GtBackgroundProcessExecution>>canTerminate}} answers false.
"
Class {
	#name : #GtBackgroundProcessExecution,
	#superclass : #Object,
	#instVars : [
		'block',
		'label',
		'priority',
		'process',
		'startTimestamp',
		'endTimestamp',
		'suspensionTimestamp',
		'announcer'
	],
	#category : #'GToolkit-Notifications-Process'
}

{ #category : #'instance creation' }
GtBackgroundProcessExecution class >> block: aBlock [
	^ self new block: aBlock
]

{ #category : #accessing }
GtBackgroundProcessExecution >> announcer [
	^ announcer
]

{ #category : #accessing }
GtBackgroundProcessExecution >> block [
	^ block
]

{ #category : #accessing }
GtBackgroundProcessExecution >> block: aBlock [
	block := aBlock
]

{ #category : #testing }
GtBackgroundProcessExecution >> canDebug [
	"Answer whether I can interrupt my process: it runs my block, is not terminating, no debugger shows it or is about to, and it does not wait where an interruption is unsafe"
	^ self hasStartedRunning
		and: [ self isAlive
				and: [ self isTerminating not
						and: [ self isSuspended not
								and: [ self hasPendingInterruption not and: [ self isInterruptibleWhereItWaits ] ] ] ] ]
]

{ #category : #testing }
GtBackgroundProcessExecution >> canTerminate [
	"Answer whether I can be terminated from outside my debugger: a debugger that shows my process terminates it itself"
	^ self isAlive and: [ self isTerminating not and: [ self isSuspended not ] ]
]

{ #category : #actions }
GtBackgroundProcessExecution >> debug [
	"Signal a resumable Halt in my process, where it is, so that a debugger opens on it.
	I do not suspend the process: a suspended process that waits on a semaphore or a delay stops waiting when it is resumed. With the Halt, a process resumed from the debugger goes on waiting. A block that handles Halt, or every exception, handles this one too"
	self canDebug ifFalse: [ ^ self ].
	process signalException: (GtBackgroundProcessDebugInterruption new messageText: 'Interrupted: ' , label)
]

{ #category : #accessing }
GtBackgroundProcessExecution >> duration [
	"Answer how long my process ran, or runs until now, or nil before it started"
	<return: #Duration or: nil>
	^ startTimestamp ifNotNil: [ :aStart | (endTimestamp ifNil: [ DateAndTime now ]) - aStart ]
]

{ #category : #accessing }
GtBackgroundProcessExecution >> durationDescription [
	^ self duration
		ifNil: [ '-' ]
		ifNotNil: [ :aDuration | (aDuration roundTo: 1 second) humanReadablePrintString ]
]

{ #category : #accessing }
GtBackgroundProcessExecution >> endTimestamp [
	^ endTimestamp
]

{ #category : #'gt-extensions' }
GtBackgroundProcessExecution >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 1;
		items: [ self summaryItems ];
		column: 'Property' text: [ :anAssociation | anAssociation key ] width: 100;
		column: 'Value' text: [ :anAssociation | anAssociation value gtDisplayString ];
		send: [ :anAssociation | anAssociation value ];
		actionUpdateButton
]

{ #category : #'error handling' }
GtBackgroundProcessExecution >> handleError: anError [
	"I am the error handler of my process. The default error handler opens a debugger on it, which suspends it"
	self markSuspended.
	^ ErrorHandler defaultErrorHandler handleError: anError
]

{ #category : #'error handling' }
GtBackgroundProcessExecution >> handleNotification: aNotification [
	^ ErrorHandler defaultErrorHandler handleNotification: aNotification
]

{ #category : #'error handling' }
GtBackgroundProcessExecution >> handleWarning: aWarning [
	"The default error handler opens a debugger on my process, as for an error"
	self markSuspended.
	^ ErrorHandler defaultErrorHandler handleWarning: aWarning
]

{ #category : #testing }
GtBackgroundProcessExecution >> hasEnded [
	^ endTimestamp notNil
]

{ #category : #testing }
GtBackgroundProcessExecution >> hasPendingInterruption [
	"Answer whether a Halt signalled by #debug is still on its way: from its injection until its process is back where it was, Process>>pvtSignal:list: is on the stack of the process"
	self isAlive ifFalse: [ ^ false ].
	^ process suspendedContext
		ifNil: [ false ]
		ifNotNil: [ :aContext |
			(aContext findContextSuchThat: [ :eachContext | eachContext method = (Process >> #pvtSignal:list:) ])
				notNil ]
]

{ #category : #testing }
GtBackgroundProcessExecution >> hasStartedRunning [
	"Answer whether my process entered my block: from then on, its ensure: block marks its end"
	^ startTimestamp notNil
]

{ #category : #initialization }
GtBackgroundProcessExecution >> initialize [
	super initialize.
	label := 'Background process'.
	priority := Processor userBackgroundPriority.
	announcer := Announcer new
]

{ #category : #testing }
GtBackgroundProcessExecution >> isAlive [
	"Answer whether my process started and did not end yet: also while it starts, waits or is suspended"
	^ process notNil and: [ self hasEnded not ]
]

{ #category : #testing }
GtBackgroundProcessExecution >> isInterruptibleWhereItWaits [
	"A running process can be interrupted. A waiting one only where the Halt of #debug leaves the wait as it was:
	- Process>>pvtSignal:list: puts the process back on its list, once the Halt is resumed, only when that list is a Semaphore, not a subclass such as the semaphore of a Mutex;
	- a process that waits in a method of a semaphore, such as Semaphore>>critical:, signals the semaphore when the debugger is closed, while it does not hold it;
	- a wait with a timeout (DelayWaitTimeout>>wait) that expires while the debugger is open goes on waiting without a timeout once resumed. Delay>>wait is safe: its delay signals the semaphore when it expires"
	| aWaitingContext aWaitingClass |
	self isAlive ifFalse: [ ^ false ].
	process isWaiting ifFalse: [ ^ true ].
	process suspendingList class = Semaphore ifFalse: [ ^ false ].
	aWaitingContext := process suspendedContext.
	aWaitingContext homeMethod = (Delay >> #wait) ifTrue: [ ^ true ].
	aWaitingClass := aWaitingContext methodClass.
	^ (aWaitingClass includesBehavior: Semaphore) not
		and: [ (aWaitingClass includesBehavior: Delay) not ]
]

{ #category : #testing }
GtBackgroundProcessExecution >> isSuspended [
	"Answer whether my process is suspended, usually because a debugger shows it"
	^ self isAlive and: [ process isSuspended ]
]

{ #category : #testing }
GtBackgroundProcessExecution >> isTerminating [
	"Answer whether my process is being terminated and runs its ensure: blocks"
	^ self isAlive and: [ process isTerminating ]
]

{ #category : #accessing }
GtBackgroundProcessExecution >> label [
	^ label
]

{ #category : #accessing }
GtBackgroundProcessExecution >> label: aString [
	label := aString
]

{ #category : #private }
GtBackgroundProcessExecution >> markEnded [
	endTimestamp := DateAndTime now.
	announcer announce: (GtBackgroundProcessExecutionEnded new execution: self)
]

{ #category : #private }
GtBackgroundProcessExecution >> markSuspended [
	suspensionTimestamp := DateAndTime now
]

{ #category : #private }
GtBackgroundProcessExecution >> newNotification [
	"The notifications open when my notification is added, and close when it is removed"
	^ (GtNotificationBackgroundProcess execution: self)
		showNotifications;
		hideNotificationsOnRemoval;
		yourself
]

{ #category : #printing }
GtBackgroundProcessExecution >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ' (';
		nextPutAll: self stateDescription;
		nextPut: $)
]

{ #category : #accessing }
GtBackgroundProcessExecution >> priority [
	^ priority
]

{ #category : #accessing }
GtBackgroundProcessExecution >> priority: anInteger [
	priority := anInteger
]

{ #category : #accessing }
GtBackgroundProcessExecution >> process [
	^ process
]

{ #category : #actions }
GtBackgroundProcessExecution >> start [
	"Start my process, once. The start timestamp is set inside the block that the ensure: protects: from then on (#hasStartedRunning), my end is marked however my process ends"
	process ifNotNil: [ ^ self ].
	process := [ [ startTimestamp := DateAndTime now.
		block value ] ensure: [ self markEnded ] ] newProcess.
	process
		priority: priority;
		name: label;
		errorHandler: self.
	process resume
]

{ #category : #accessing }
GtBackgroundProcessExecution >> startTimestamp [
	^ startTimestamp
]

{ #category : #actions }
GtBackgroundProcessExecution >> startWithNotificationIn: anElement [
	"Show my notification in the space of anElement while my process lives, and start it, once"
	process ifNotNil: [ ^ self ].
	self newNotification registerNotificationsIn: anElement.
	self start
]

{ #category : #accessing }
GtBackgroundProcessExecution >> stateDescription [
	self hasEnded ifTrue: [ ^ 'Ended' ].
	process ifNil: [ ^ 'Not started' ].
	self hasStartedRunning ifFalse: [ ^ 'Starting' ].
	self isTerminating ifTrue: [ ^ 'Terminating' ].
	self isSuspended ifTrue: [ ^ 'Suspended in a debugger' ].
	^ process isWaiting
		ifTrue: [ 'Waiting' ]
		ifFalse: [ 'Running' ]
]

{ #category : #accessing }
GtBackgroundProcessExecution >> statusDescription [
	"While a debugger shows my process, its duration goes on but tells little: the time the debugger suspended it tells more. A debugger may also show it while it terminates, on an ensure: block that failed"
	^ (self isSuspended and: [ suspensionTimestamp notNil ])
		ifTrue: [ 'Suspended in a debugger at ' , suspensionTimestamp asTime print24 ]
		ifFalse: [ self stateDescription , ', ' , self durationDescription ]
]

{ #category : #private }
GtBackgroundProcessExecution >> summaryItems [
	^ {'Label' -> label.
		'State' -> self stateDescription.
		'Started' -> startTimestamp.
		'Ended' -> endTimestamp.
		'Duration' -> self duration.
		'Suspended' -> suspensionTimestamp.
		'Process' -> process}
]

{ #category : #accessing }
GtBackgroundProcessExecution >> suspensionTimestamp [
	"Answer when an unhandled error, or #debug, last opened a debugger on my process, or nil"
	^ suspensionTimestamp
]

{ #category : #actions }
GtBackgroundProcessExecution >> terminate [
	"Terminate my process and answer once its ensure: blocks ran. A debugger that shows it stays open on the terminated process.
	A second termination would cut short the ensure: blocks that run: I do not terminate a process that is terminating.
	An ensure: block that fails while my process terminates opens a debugger, and Process>>terminate answers before my process ended: it ends when that debugger is closed.
	A process terminated before it first ran never entered the ensure: block that marks its end, so I mark it"
	self isAlive ifFalse: [ ^ self ].
	self isTerminating ifFalse: [ process terminate ].
	(process isTerminated and: [ self hasEnded not ]) ifTrue: [ self markEnded ]
]

{ #category : #actions }
GtBackgroundProcessExecution >> terminateInAnotherProcess [
	"Terminate my process from a new process, without waiting for its ensure: blocks, which may take long or wait for the caller, e.g. the UI process.
	Process>>terminate runs them just above the priority of the process that sends it: that process has my priority, so that they do not slow down the UI. A debugger may open on my process before that process runs: it checks again"
	self canTerminate ifFalse: [ ^ self ].
	[ self canTerminate ifTrue: [ self terminate ] ]
		forkAt: priority
		named: 'Terminate ' , label
]
