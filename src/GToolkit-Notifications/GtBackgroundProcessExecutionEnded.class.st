"
I am announced by a {{gtClass:GtBackgroundProcessExecution}} when its process ends, however it ends, from that process.
"
Class {
	#name : #GtBackgroundProcessExecutionEnded,
	#superclass : #Announcement,
	#instVars : [
		'execution'
	],
	#category : #'GToolkit-Notifications-Process'
}

{ #category : #accessing }
GtBackgroundProcessExecutionEnded >> execution [
	^ execution
]

{ #category : #accessing }
GtBackgroundProcessExecutionEnded >> execution: anExecution [
	execution := anExecution
]
