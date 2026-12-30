"
I show a {{gtClass:GtNotificationBackgroundProcess}}: the label of its execution, the state and duration of the process, or the time a debugger suspended it ({{gtMethod:GtBackgroundProcessExecution>>statusDescription}}), and Debug and Terminate buttons. Terminate is hidden while it cannot terminate the process, e.g. while a debugger shows it. I update myself every second.
"
Class {
	#name : #GtNotificationBackgroundProcessElement,
	#superclass : #GtNotificationEventElement,
	#instVars : [
		'borderElement',
		'executionLabel',
		'statusLabel',
		'debugButton',
		'terminateButton'
	],
	#category : #'GToolkit-Notifications-Process'
}

{ #category : #'private - actions' }
GtNotificationBackgroundProcessElement >> debug [
	self notificationDo: [ :aNotification | aNotification execution debug ].
	self updateContent
]

{ #category : #initialization }
GtNotificationBackgroundProcessElement >> defaultLayout [
	^ BlLinearLayout vertical alignCenterRight
]

{ #category : #initialization }
GtNotificationBackgroundProcessElement >> initialize [
	super initialize.
	self initializeBorderElement.
	executionLabel := BrLabel new
			id: #executionLabel;
			aptitude: BrGlamorousLabelAptitude new bold;
			hMatchParent;
			text: ''.
	statusLabel := BrLabel new
			id: #status;
			aptitude: (BrGlamorousLabelAptitude new foreground: Color gray);
			hMatchParent;
			text: ''.
	debugButton := self
			newButtonWithId: #debug
			icon: BrGlamorousVectorIcons debug
			label: 'Debug'
			action: [ self debug ].
	terminateButton := self
			newButtonWithId: #terminate
			icon: BrGlamorousVectorIcons cancel
			label: 'Terminate'
			action: [ self terminate ].
	borderElement
		containerDo: [ :aContainer |
			aContainer
				addChild: executionLabel;
				addChild: statusLabel;
				addChild: (BrToolbar new
						aptitude: BrGlamorousToolbarAptitude new;
						margin: (BlInsets top: 5);
						addItem: debugButton;
						addItem: terminateButton) ].
	self addChild: borderElement as: #border.
	self
		addAptitude: (BrLayoutResizerAptitude new
				hInherit;
				vAnyToFitContent;
				hInherit: borderElement;
				vAnyToFitContent: borderElement).
	self
		enqueueTask: (BlRepeatedTaskAction new
				delay: 1 second;
				action: [ self updateContent ])
]

{ #category : #initialization }
GtNotificationBackgroundProcessElement >> initializeBorderElement [
	borderElement := GtNotificationBorderElement new
			withCloseButtonAction: [ self dismiss ]
]

{ #category : #'private - instance creation' }
GtNotificationBackgroundProcessElement >> newButtonWithId: aSymbol icon: anIcon label: aString action: aBlock [
	^ BrButton new
		id: aSymbol;
		aptitude: BrGlamorousButtonWithIconAndLabelAptitude;
		beSmallSize;
		icon: anIcon;
		label: aString;
		action: aBlock
]

{ #category : #'private - hooks' }
GtNotificationBackgroundProcessElement >> onNotificationChanged [
	super onNotificationChanged.
	self updateContent
]

{ #category : #'private - actions' }
GtNotificationBackgroundProcessElement >> terminate [
	self notificationDo: [ :aNotification | aNotification execution terminateInAnotherProcess ]
]

{ #category : #'private - updating' }
GtNotificationBackgroundProcessElement >> updateContent [
	self
		notificationDo: [ :aNotification |
			| anExecution |
			anExecution := aNotification execution.
			executionLabel text: anExecution label.
			statusLabel text: anExecution statusDescription.
			debugButton enabled: anExecution canDebug.
			terminateButton
				visibility: (anExecution canTerminate
						ifTrue: [ BlVisibility visible ]
						ifFalse: [ BlVisibility gone ]) ]
]
