"
I am the resumable Halt that {{gtMethod:GtBackgroundProcessExecution>>debug}} signals in the process of the execution, where it is, so that a debugger opens on it. Code that handles Halt, e.g. to record it, can leave me out so that Debug still opens a debugger.
"
Class {
	#name : #GtBackgroundProcessDebugInterruption,
	#superclass : #Halt,
	#category : #'GToolkit-Notifications-Process'
}
