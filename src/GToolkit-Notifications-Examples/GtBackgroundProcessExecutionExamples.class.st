"
I show a {{gtClass:GtBackgroundProcessExecution}} and its {{gtClass:GtNotificationBackgroundProcess}}: the notification is removed when the process ends, and removing it terminates the process. The examples handle the Halt of {{gtMethod:GtBackgroundProcessExecution>>debug}} in the block, so no debugger opens.
"
Class {
	#name : #GtBackgroundProcessExecutionExamples,
	#superclass : #Object,
	#category : #'GToolkit-Notifications-Examples-Process'
}

{ #category : #'examples - element' }
GtBackgroundProcessExecutionExamples >> debugButtonInterruptsTheProcess [
	"The block handles the interruption instead of a debugger"
	<gtExample>
	<return: #GtNotificationBackgroundProcessElement>
	| aSemaphore theInterruptions anExecution anElement |
	aSemaphore := Semaphore new.
	theInterruptions := OrderedCollection new.
	anExecution := (GtBackgroundProcessExecution
			block: [ [ aSemaphore wait ]
					on: GtBackgroundProcessDebugInterruption
					do: [ :anInterruption |
						theInterruptions add: anInterruption messageText.
						anInterruption resume ] ]) priority: Processor activePriority - 1.
	[ self start: anExecution untilItWaitsOn: aSemaphore.
	anElement := (GtNotificationBackgroundProcess execution: anExecution) asElement.
	BlSpace new root addChild: anElement.
	(anElement query // #debug) anyOne viewModel clickEvent: BlClickEvent new.
	self waitUntil: [ theInterruptions notEmpty ].
	self assert: anExecution hasEnded not ] ensure: [ anExecution terminate ].
	^ anElement
]

{ #category : #'examples - debug' }
GtBackgroundProcessExecutionExamples >> debuggableWhileWaitingOnDelay [
	"Debug is allowed while the process waits on a delay: the delay signals its semaphore when it expires, also while a debugger shows the process"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| anExecution |
	anExecution := (GtBackgroundProcessExecution block: [ (Delay forSeconds: 30) wait ]) start.
	[ self waitUntil: [ anExecution process isWaiting ].
	self assert: anExecution canDebug ] ensure: [ anExecution terminate ].
	^ anExecution
]

{ #category : #'examples - element' }
GtBackgroundProcessExecutionExamples >> elementOfRunningProcess [
	"The element updates itself every second, in the UI process of its space"
	<gtExample>
	<return: #GtNotificationBackgroundProcessElement>
	| anExecution anElement aSpace |
	anExecution := self runningExecutionWaitingOn: Semaphore new.
	[ anElement := (GtNotificationBackgroundProcess execution: anExecution) asElement.
	aSpace := BlSpace new.
	aSpace root addChild: anElement.
	self assert: (self labelOf: #executionLabel in: anElement) equals: 'Wait'.
	self assert: ((self labelOf: #status in: anElement) beginsWith: 'Waiting, ').
	self assert: (anElement query // #debug) anyOne isEnabled.
	self assert: (anElement query // #terminate) anyOne visibility equals: BlVisibility visible ]
		ensure: [ anExecution terminate ].
	self waitUntil: [ aSpace pulse. (self labelOf: #status in: anElement) beginsWith: 'Ended, ' ].
	self assert: (anElement query // #debug) anyOne isEnabled not.
	self assert: (anElement query // #terminate) anyOne visibility equals: BlVisibility gone.
	^ anElement
]

{ #category : #'examples - element' }
GtBackgroundProcessExecutionExamples >> elementOfSuspendedProcess [
	"While a debugger shows the process, the element shows when it was suspended instead of a duration, and no Terminate: the debugger terminates the process"
	<gtExample>
	<return: #GtNotificationBackgroundProcessElement>
	| anExecution anElement |
	anExecution := GtBackgroundProcessExecution
			block: [ self suspendAsADebugger ].
	[ anExecution start.
	self waitUntil: [ anExecution isSuspended ].
	anElement := (GtNotificationBackgroundProcess execution: anExecution) asElement.
	BlSpace new root addChild: anElement.
	self
		assert: (self labelOf: #status in: anElement)
		equals: 'Suspended in a debugger at ' , anExecution suspensionTimestamp asTime print24.
	self assert: (anElement query // #debug) anyOne isEnabled not.
	self assert: (anElement query // #terminate) anyOne visibility equals: BlVisibility gone ]
		ensure: [ anExecution terminate ].
	^ anElement
]

{ #category : #'examples - execution' }
GtBackgroundProcessExecutionExamples >> endedExecution [
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| anExecution anEndCount |
	anExecution := self notStartedExecution.
	anEndCount := 0.
	anExecution announcer
		when: GtBackgroundProcessExecutionEnded
		do: [ :anAnnouncement | anEndCount := anEndCount + 1 ]
		for: self.
	anExecution start.
	self waitUntil: [ anExecution process isTerminated ].
	self assert: anExecution hasEnded.
	self assert: anExecution isAlive not.
	self assert: anEndCount equals: 1.
	self assert: anExecution startTimestamp <= anExecution endTimestamp.
	self assert: anExecution printString equals: 'Answer 42 (Ended)'.
	^ anExecution
]

{ #category : #'examples - debug' }
GtBackgroundProcessExecutionExamples >> interruptedExecutionGoesOnWaiting [
	"Debug signals a resumable Halt where the process waits. Here the block handles the Halt instead of a debugger and resumes it, as Proceed in a debugger does: the process goes on waiting on its semaphore"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| aSemaphore theInterruptions anExecution |
	aSemaphore := Semaphore new.
	theInterruptions := OrderedCollection new.
	anExecution := (GtBackgroundProcessExecution
			block: [ [ aSemaphore wait ]
					on: GtBackgroundProcessDebugInterruption
					do: [ :anInterruption |
						theInterruptions add: anInterruption messageText.
						anInterruption resume ] ]) priority: Processor activePriority - 1.
	self start: anExecution untilItWaitsOn: aSemaphore.
	[ self assert: anExecution canDebug.
	anExecution debug.
	self assert: anExecution hasPendingInterruption.
	self assert: anExecution canDebug not.
	self waitUntil: [ theInterruptions notEmpty ].
	self waitUntil: [ anExecution process suspendingList == aSemaphore ].
	self assert: theInterruptions asArray equals: #('Interrupted: Background process').
	self assert: anExecution hasEnded not.
	self assert: anExecution canDebug.
	aSemaphore signal.
	self waitUntil: [ anExecution hasEnded ] ] ensure: [ anExecution terminate ].
	^ anExecution
]

{ #category : #'examples - debug' }
GtBackgroundProcessExecutionExamples >> interruptedRunningExecutionGoesOn [
	"A process that runs, and does not wait, is interrupted where it runs"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| isDone theInterruptions anExecution |
	isDone := false.
	theInterruptions := OrderedCollection new.
	anExecution := (GtBackgroundProcessExecution
			block: [ [ [ isDone ] whileFalse: [ Processor yield ] ]
					on: GtBackgroundProcessDebugInterruption
					do: [ :anInterruption |
						theInterruptions add: anInterruption messageText.
						anInterruption resume ] ]) priority: Processor activePriority - 1.
	[ anExecution start.
	self waitUntil: [ anExecution hasStartedRunning ].
	self assert: anExecution process isWaiting not.
	self assert: anExecution canDebug.
	anExecution debug.
	self waitUntil: [ theInterruptions notEmpty ].
	self assert: anExecution hasEnded not.
	isDone := true.
	self waitUntil: [ anExecution hasEnded ] ] ensure: [ anExecution terminate ].
	^ anExecution
]

{ #category : #private }
GtBackgroundProcessExecutionExamples >> labelOf: anId in: anElement [
	^ (anElement query // anId) anyOne text asString
]

{ #category : #'examples - debug' }
GtBackgroundProcessExecutionExamples >> notDebuggableWhileWaitingForMutex [
	"A resumed Halt puts a waiting process back only on a Semaphore, not on the semaphore of a Mutex, which is of a subclass"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| aMutex hasLocked aRelease aHolder anExecution |
	aMutex := Mutex new.
	hasLocked := Semaphore new.
	aRelease := Semaphore new.
	aHolder := [ aMutex critical: [ hasLocked signal. aRelease wait ] ] forkAt: Processor activePriority - 1.
	[ self waitFor: hasLocked.
	anExecution := (GtBackgroundProcessExecution block: [ aMutex critical: [ ] ]) start.
	self waitUntil: [ anExecution process isWaiting ].
	self assert: anExecution canDebug not.
	self assert: anExecution printString equals: 'Background process (Waiting)' ]
		ensure: [ anExecution ifNotNil: [ anExecution terminate ].
			aRelease signal ].
	self waitUntil: [ aHolder isTerminated ].
	^ anExecution
]

{ #category : #'examples - debug' }
GtBackgroundProcessExecutionExamples >> notDebuggableWhileWaitingInCritical [
	"Closing a debugger on a process that waits in Semaphore>>critical: would signal a semaphore it does not hold"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| aSemaphore anExecution |
	aSemaphore := Semaphore new.
	anExecution := self
			start: (GtBackgroundProcessExecution block: [ aSemaphore critical: [ ] ])
			untilItWaitsOn: aSemaphore.
	[ self assert: anExecution canDebug not.
	anExecution debug.
	self assert: anExecution hasPendingInterruption not ] ensure: [ anExecution terminate ].
	^ anExecution
]

{ #category : #'examples - debug' }
GtBackgroundProcessExecutionExamples >> notDebuggableWhileWaitingOnSemaphoreSubclass [
	"A resumed Halt puts a waiting process back on a Semaphore, not on an instance of a subclass"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| aSemaphore anExecution |
	aSemaphore := AsyncSemaphoreForMutualExclusion new.
	anExecution := self
			start: (GtBackgroundProcessExecution block: [ aSemaphore wait ])
			untilItWaitsOn: aSemaphore.
	[ self assert: anExecution canDebug not ] ensure: [ anExecution terminate ].
	^ anExecution
]

{ #category : #'examples - debug' }
GtBackgroundProcessExecutionExamples >> notDebuggableWhileWaitingWithTimeout [
	"A wait with a timeout that expires while a debugger shows the process would go on waiting without a timeout"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| aSemaphore anExecution |
	aSemaphore := Semaphore new.
	anExecution := self
			start: (GtBackgroundProcessExecution block: [ aSemaphore waitTimeoutSeconds: 30 ])
			untilItWaitsOn: aSemaphore.
	[ self assert: anExecution canDebug not ] ensure: [ anExecution terminate ].
	^ anExecution
]

{ #category : #'examples - execution' }
GtBackgroundProcessExecutionExamples >> notStartedExecution [
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| anExecution |
	anExecution := (GtBackgroundProcessExecution block: [ 42 ]) label: 'Answer 42'.
	self assert: anExecution process isNil.
	self assert: anExecution isAlive not.
	self assert: anExecution hasEnded not.
	self assert: anExecution canDebug not.
	self assert: anExecution durationDescription equals: '-'.
	self assert: anExecution printString equals: 'Answer 42 (Not started)'.
	anExecution
		terminate;
		debug.
	self assert: anExecution process isNil.
	^ anExecution
]

{ #category : #'examples - notification' }
GtBackgroundProcessExecutionExamples >> notificationOfEndedProcessRemovedWhenAdded [
	<gtExample>
	<return: #GtNotifications>
	| anExecution aNotification theNotifications |
	anExecution := GtBackgroundProcessExecution block: [ 42 ].
	aNotification := GtNotificationBackgroundProcess execution: anExecution.
	anExecution start.
	self waitUntil: [ anExecution hasEnded ].
	theNotifications := self notificationsWith: aNotification.
	self assert: theNotifications size equals: 0.
	^ theNotifications
]

{ #category : #'examples - notification' }
GtBackgroundProcessExecutionExamples >> notificationRemovedWhenProcessEnds [
	<gtExample>
	<return: #GtNotifications>
	| aSemaphore anExecution theNotifications |
	aSemaphore := Semaphore new.
	anExecution := GtBackgroundProcessExecution block: [ aSemaphore wait ].
	theNotifications := self notificationsWith: (GtNotificationBackgroundProcess execution: anExecution).
	[ self start: anExecution untilItWaitsOn: aSemaphore.
	self assert: theNotifications size equals: 1.
	aSemaphore signal.
	self waitUntil: [ theNotifications size = 0 ].
	self assert: anExecution hasEnded ] ensure: [ anExecution terminate ].
	^ theNotifications
]

{ #category : #'examples - notification' }
GtBackgroundProcessExecutionExamples >> notificationStaysWhileSuspendedAndIsRemovedAfterResume [
	"A suspended process, as a debugger suspends it, keeps its notification; resumed, it completes and the notification is removed"
	<gtExample>
	<return: #GtNotifications>
	| isDone anExecution theNotifications |
	isDone := false.
	anExecution := GtBackgroundProcessExecution
			block: [ [ isDone ] whileFalse: [ (Delay forMilliseconds: 10) wait ] ].
	theNotifications := self notificationsWith: (GtNotificationBackgroundProcess execution: anExecution).
	[ anExecution start.
	self waitUntil: [ anExecution hasStartedRunning ].
	anExecution process suspend.
	(Delay forMilliseconds: 50) wait.
	self assert: anExecution isSuspended.
	self assert: theNotifications size equals: 1.
	anExecution process resume.
	isDone := true.
	self waitUntil: [ theNotifications size = 0 ].
	self assert: anExecution hasEnded ] ensure: [ anExecution terminate ].
	^ theNotifications
]

{ #category : #private }
GtBackgroundProcessExecutionExamples >> notificationsWith: aNotification [
	| theNotifications |
	theNotifications := GtNotifications new.
	theNotifications addNotification: aNotification.
	^ theNotifications
]

{ #category : #'examples - notification' }
GtBackgroundProcessExecutionExamples >> onlyLastRemovedNotificationHidesTheNotifications [
	"The notifications stay open while they show other notifications, such as another process"
	<gtExample>
	<return: #GtNotifications>
	| theNotifications aFirstNotification aSecondNotification |
	theNotifications := GtNotifications new.
	aFirstNotification := (GtBackgroundProcessExecution block: [ 1 ]) newNotification.
	aSecondNotification := (GtBackgroundProcessExecution block: [ 2 ]) newNotification.
	theNotifications
		addNotification: aFirstNotification;
		addNotification: aSecondNotification.
	theNotifications removeNotification: aFirstNotification.
	self assert: aFirstNotification shouldHideNotificationsOnRemoval not.
	theNotifications removeNotification: aSecondNotification.
	self assert: aSecondNotification shouldHideNotificationsOnRemoval.
	^ theNotifications
]

{ #category : #'examples - notification' }
GtBackgroundProcessExecutionExamples >> removingNotificationOfSuspendedProcessKeepsIt [
	"A debugger shows the process: removing its notification does not terminate it, the debugger does"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| anExecution aNotification theNotifications |
	anExecution := GtBackgroundProcessExecution block: [ self suspendAsADebugger ].
	aNotification := GtNotificationBackgroundProcess execution: anExecution.
	theNotifications := self notificationsWith: aNotification.
	[ anExecution start.
	self waitUntil: [ anExecution isSuspended ].
	aNotification requestRemoval.
	self assert: theNotifications size equals: 0.
	(Delay forMilliseconds: 50) wait.
	self assert: anExecution isAlive.
	self assert: anExecution isSuspended ] ensure: [ anExecution terminate ].
	self assert: anExecution hasEnded.
	^ anExecution
]

{ #category : #'examples - notification' }
GtBackgroundProcessExecutionExamples >> removingNotificationTerminatesProcess [
	<gtExample>
	<return: #GtNotifications>
	| aSemaphore hasUnwound anExecution aNotification theNotifications |
	aSemaphore := Semaphore new.
	hasUnwound := false.
	anExecution := GtBackgroundProcessExecution
			block: [ [ aSemaphore wait ] ensure: [ hasUnwound := true ] ].
	aNotification := GtNotificationBackgroundProcess execution: anExecution.
	theNotifications := self notificationsWith: aNotification.
	[ self start: anExecution untilItWaitsOn: aSemaphore.
	aNotification requestRemoval.
	self assert: theNotifications size equals: 0.
	self waitUntil: [ anExecution hasEnded ].
	self assert: hasUnwound ] ensure: [ anExecution terminate ].
	^ theNotifications
]

{ #category : #private }
GtBackgroundProcessExecutionExamples >> runningExecutionWaitingOn: aSemaphore [
	^ self
		start: ((GtBackgroundProcessExecution block: [ aSemaphore wait ]) label: 'Wait')
		untilItWaitsOn: aSemaphore
]

{ #category : #private }
GtBackgroundProcessExecutionExamples >> start: anExecution untilItWaitsOn: aSemaphore [
	anExecution start.
	self waitUntil: [ anExecution process suspendingList == aSemaphore ].
	^ anExecution
]

{ #category : #'examples - execution' }
GtBackgroundProcessExecutionExamples >> startedOnce [
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| anExecution aCount aProcess |
	aCount := 0.
	anExecution := GtBackgroundProcessExecution block: [ aCount := aCount + 1 ].
	anExecution start.
	aProcess := anExecution process.
	anExecution start.
	self waitUntil: [ anExecution hasEnded ].
	anExecution start.
	self assert: anExecution process equals: aProcess.
	self assert: aCount equals: 1.
	^ anExecution
]

{ #category : #'examples - notification' }
GtBackgroundProcessExecutionExamples >> startedWithNotification [
	"The notification is shown in the space of the element while the process lives. It opens the notifications when it is added, and closes them when it is removed"
	<gtExample>
	<return: #GtNotificationsBadgeElement>
	| aSemaphore anExecution anElement aSpace aBadge aNotification |
	aSemaphore := Semaphore new.
	anExecution := GtBackgroundProcessExecution block: [ aSemaphore wait ].
	anElement := BlElement new.
	aSpace := BlSpace new.
	aSpace root addChild: anElement.
	[ anExecution startWithNotificationIn: anElement.
	aSpace pulse.
	aBadge := (aSpace root query // GtNotificationsBadgeElement) anyOne.
	self assert: aBadge notifications size equals: 1.
	aNotification := aBadge notifications asArray first.
	self assert: aNotification execution equals: anExecution.
	self assert: aNotification shouldShowNotifications.
	self assert: aNotification shouldHideNotificationsOnRemoval.
	aSemaphore signal.
	self waitUntil: [ aSpace pulse. aBadge notifications size = 0 ] ] ensure: [ anExecution terminate ].
	^ aBadge
]

{ #category : #private }
GtBackgroundProcessExecutionExamples >> suspendAsADebugger [
	"Suspend the active process, the process of an execution, as its error handler and the debugger it opens do with an unhandled error, without opening one.
	The examples do not signal an exception for it: when they run in a TestExecutionEnvironment, its ProcessMonitorTestService handles every exception of a forked process. The error handler of the execution itself, #handleError:, is not run: it opens a debugger"
	Processor activeProcess errorHandler markSuspended.
	Processor activeProcess suspend
]

{ #category : #'examples - execution' }
GtBackgroundProcessExecutionExamples >> suspendedExecution [
	"A process suspended in a debugger is alive. It is not debugged again, and its debugger terminates it, not the execution. Its status tells when it was suspended"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| anExecution aContext |
	anExecution := (GtBackgroundProcessExecution
			block: [ self suspendAsADebugger ]) label: 'Wait'.
	[ anExecution start.
	self assert: anExecution process errorHandler equals: anExecution.
	self waitUntil: [ anExecution isSuspended ].
	self assert: anExecution isAlive.
	self assert: anExecution canDebug not.
	self assert: anExecution canTerminate not.
	self assert: anExecution printString equals: 'Wait (Suspended in a debugger)'.
	self
		assert: anExecution statusDescription
		equals: 'Suspended in a debugger at ' , anExecution suspensionTimestamp asTime print24.
	aContext := anExecution process suspendedContext.
	anExecution debug.
	self assert: anExecution process suspendedContext equals: aContext ] ensure: [ anExecution terminate ].
	self assert: anExecution hasEnded.
	self assert: anExecution isSuspended not.
	^ anExecution
]

{ #category : #'examples - element' }
GtBackgroundProcessExecutionExamples >> terminateButtonTerminatesTheProcess [
	<gtExample>
	<return: #GtNotificationBackgroundProcessElement>
	| anExecution anElement |
	anExecution := self runningExecutionWaitingOn: Semaphore new.
	[ anElement := (GtNotificationBackgroundProcess execution: anExecution) asElement.
	BlSpace new root addChild: anElement.
	(anElement query // #terminate) anyOne viewModel clickEvent: BlClickEvent new.
	self waitUntil: [ anExecution hasEnded ] ] ensure: [ anExecution terminate ].
	^ anElement
]

{ #category : #'examples - execution' }
GtBackgroundProcessExecutionExamples >> terminatedBeforeFirstRun [
	"Started from a process of a higher priority, the process did not run yet: it never entered its ensure: block"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| hasRun anExecution |
	hasRun := false.
	anExecution := GtBackgroundProcessExecution block: [ hasRun := true ].
	anExecution
		priority: Processor activePriority - 1;
		start.
	self assert: anExecution printString equals: 'Background process (Starting)'.
	self assert: anExecution canDebug not.
	anExecution terminate.
	self assert: hasRun not.
	self assert: anExecution hasEnded.
	self assert: anExecution process isTerminated.
	^ anExecution
]

{ #category : #'examples - execution' }
GtBackgroundProcessExecutionExamples >> terminatedExecution [
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| aSemaphore hasUnwound anExecution |
	aSemaphore := Semaphore new.
	hasUnwound := false.
	anExecution := GtBackgroundProcessExecution
			block: [ [ aSemaphore wait ] ensure: [ hasUnwound := true ] ].
	[ self start: anExecution untilItWaitsOn: aSemaphore.
	self assert: anExecution printString equals: 'Background process (Waiting)'.
	anExecution terminate.
	self assert: hasUnwound.
	self assert: anExecution hasEnded.
	self assert: anExecution process isTerminated ] ensure: [ anExecution terminate ].
	^ anExecution
]

{ #category : #'examples - execution' }
GtBackgroundProcessExecutionExamples >> terminatedInAnotherProcess [
	"The caller does not wait for the ensure: blocks of the process, e.g. the UI process when a button terminates it"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| aSemaphore anExecution |
	aSemaphore := Semaphore new.
	anExecution := GtBackgroundProcessExecution
			block: [ [ aSemaphore wait ] ensure: [ (Delay forMilliseconds: 200) wait ] ].
	[ self start: anExecution untilItWaitsOn: aSemaphore.
	anExecution terminateInAnotherProcess.
	self assert: anExecution hasEnded not.
	self waitUntil: [ anExecution hasEnded ] ] ensure: [ anExecution terminate ].
	^ anExecution
]

{ #category : #'examples - execution' }
GtBackgroundProcessExecutionExamples >> terminatingProcessIsNotTerminatedAgain [
	"A second termination would cut short the ensure: blocks that run: this one runs until the example lets it go on"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| aSemaphore anUnwindSemaphore hasUnwound anExecution |
	aSemaphore := Semaphore new.
	anUnwindSemaphore := Semaphore new.
	hasUnwound := false.
	anExecution := GtBackgroundProcessExecution
			block: [ [ aSemaphore wait ]
					ensure: [ anUnwindSemaphore wait.
						hasUnwound := true ] ].
	self start: anExecution untilItWaitsOn: aSemaphore.
	[ anExecution terminateInAnotherProcess.
	self waitUntil: [ anExecution isTerminating ].
	self assert: anExecution printString equals: 'Background process (Terminating)'.
	self assert: anExecution canDebug not.
	anExecution
		terminate;
		terminateInAnotherProcess.
	self assert: hasUnwound not.
	self assert: anExecution hasEnded not ] ensure: [ anUnwindSemaphore signal ].
	self waitUntil: [ anExecution hasEnded ].
	self assert: hasUnwound.
	^ anExecution
]

{ #category : #'examples - execution' }
GtBackgroundProcessExecutionExamples >> terminationEndsWhenAFailingEnsureBlockEnds [
	"An ensure: block that fails while the process terminates opens a debugger, here replaced by an exception that suspends the process, and Process>>terminate answers before the process ended. The execution ends, once, when the process does"
	<gtExample>
	<return: #GtBackgroundProcessExecution>
	| aSemaphore anExecution theEnds |
	aSemaphore := Semaphore new.
	theEnds := OrderedCollection new.
	anExecution := GtBackgroundProcessExecution
			block: [ [ aSemaphore wait ] ensure: [ GtBackgroundProcessSuspendingUnhandledException new signal ] ].
	anExecution announcer
		when: GtBackgroundProcessExecutionEnded
		do: [ :anAnnouncement | theEnds add: anAnnouncement ]
		for: self.
	self start: anExecution untilItWaitsOn: aSemaphore.
	[ anExecution terminate.
	self assert: anExecution hasEnded not.
	self assert: anExecution printString equals: 'Background process (Terminating)' ]
		ensure: [ anExecution process isSuspended ifTrue: [ anExecution process resume ] ].
	self waitUntil: [ anExecution hasEnded ].
	self assert: anExecution process isTerminated.
	self assert: theEnds size equals: 1.
	^ anExecution
]

{ #category : #private }
GtBackgroundProcessExecutionExamples >> waitFor: aSemaphore [
	self assert: (aSemaphore waitTimeoutSeconds: 5) not
]

{ #category : #private }
GtBackgroundProcessExecutionExamples >> waitUntil: aBlock [
	| aCount |
	aCount := 0.
	[ aBlock value or: [ aCount > 500 ] ]
		whileFalse: [ aCount := aCount + 1.
			(Delay forMilliseconds: 10) wait ].
	self assert: aBlock value
]
