//
//  DesignSystem.swift
//
//
//  Created by Khoi Nguyen on 7/11/24.
//

import SwiftUI

struct DesignSystem {
    static let primaryTextFont = Font.system(size: 20, weight: .medium)
    static let secondaryTextFont = Font.system(size: 16, weight: .regular)
}


/*
 1. Typography and Font
 Text Hierarchy:
 "Today Quest" (Header)

 Font Size: Large (e.g., 24-28 pt)
 Weight: Bold
 Color: Primary color (e.g., #1E1E1E for light mode, #FFFFFF for dark mode) for contrast.
 Task Title (e.g., "Bshsbheb")

 Font Size: Medium-Large (e.g., 18-20 pt)
 Weight: Medium or Semi-bold
 Color: Black or near-black in light mode (e.g., #333333), and light gray for dark mode (e.g., #EAEAEA).
 Task Description (e.g., "Absushsh Hebsbs Nshsbnssk")

 Font Size: Medium-Small (e.g., 14-16 pt)
 Weight: Regular
 Color: Medium gray in light mode (e.g., #666666), and a lighter gray in dark mode (e.g., #BBBBBB).
 Completed Task (Strike-through effect)

 Font Size: Consistent with Task Title and Description
 Weight: Regular, but with strike-through or lighter opacity (50-70%)
 Color: Light gray for light mode (e.g., #A0A0A0), and dimmed gray for dark mode (e.g., #666666).
 Font Weight and Color for Different States:
 Primary Text: Bold and dark in light mode (#333333), bold and light in dark mode (#EAEAEA).
 Secondary Text: Medium gray for both modes (#666666 for light mode, #BBBBBB for dark mode).
 Completed Task: Lighter gray with strike-through (light mode: #A0A0A0, dark mode: #666666).
 
 
 2. Color Palette for Light and Dark Mode
 Light Mode Palette:
 Background: #F7F7F7
 Primary Text (Headers, main items): #333333
 Secondary Text (Descriptions): #666666
 Completed Task Text: #A0A0A0
 Checkbox Unchecked: #B0B0B0
 Checkbox Checked: #007AFF (a blue that’s visually friendly in both modes)
 Button and Icons (e.g., Add Task, Update): #007AFF (blue for primary buttons)
 Dividers (if used): #E0E0E0
 Dark Mode Palette:
 Background: #1E1E1E
 Primary Text (Headers, main items): #EAEAEA
 Secondary Text (Descriptions): #BBBBBB
 Completed Task Text: #666666
 Checkbox Unchecked: #555555
 Checkbox Checked: #1E90FF (slightly muted blue for dark mode)
 Button and Icons (e.g., Add Task, Update): #1E90FF (blue for primary buttons in dark mode)
 Dividers (if used): #333333
 Icon Suggestion:
 Update Button (Second Image): A circular arrow icon would be clear and intuitive for updating the task. This icon can be in the primary blue color (#007AFF for light mode, #1E90FF for dark mode) to keep consistency.
 */
