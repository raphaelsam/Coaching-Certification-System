# Coaching Certification System Smart Contract

A comprehensive Clarity smart contract for managing coaching certifications, courses, enrollments, and coach profiles on the Stacks blockchain.

## Overview

This smart contract provides a complete certification management system where authorized issuers can create courses, students can enroll and complete them, and coaches receive verifiable certifications upon completion. The system includes prerequisite checking, progress tracking, and certification lifecycle management.

## Features

### 🎓 Course Management
- Create courses with detailed information (name, description, level, duration)
- Set course capacity limits and prerequisites
- Enable/disable courses dynamically
- Track enrollment counts in real-time

### 📝 Enrollment System
- Students enroll in courses with automatic prerequisite validation
- Track individual progress (0-100%)
- Prevent duplicate enrollments
- Instructors can mark courses as completed with final scores

### 🏆 Certification Lifecycle
- Issue certifications with expiration dates
- Five certification levels: beginner, intermediate, advanced, expert, master
- Revoke certifications when necessary
- Renew certifications before expiration
- Automatic status tracking (active/revoked/expired)

### 👤 Coach Profiles
- Register as a coach with name and specialization
- Update profile information
- Track total and active certifications
- Registration timestamp for accountability

### 🔐 Authorization & Security
- Contract owner controls authorized issuers
- Role-based access control (owner, issuers, instructors, students)
- Input validation for all user-provided data
- Comprehensive error handling

## Architecture

### Data Structures

**Certifications**
- Stores certification details including coach, course, validity period, level, status, and score

**Courses**
- Contains course metadata, enrollment limits, prerequisites, and instructor information

**Enrollments**
- Tracks student course participation, progress, completion status, and final scores

**Coach Profiles**
- Maintains coach information and certification statistics

**Authorization Maps**
- `authorized-issuers`: Principals allowed to issue certifications
- `course-instructors`: Maps instructors to their courses
- `student-courses`: Links students to their enrollment records

## Functions

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-certification` | Retrieve certification details by ID |
| `get-course` | Get course information by ID |
| `get-enrollment` | Fetch enrollment details by ID |
| `get-coach-profile` | View coach profile information |
| `is-authorized-issuer` | Check if a principal is an authorized issuer |
| `is-certification-valid` | Verify if certification is active and not expired |
| `get-student-enrollment` | Get enrollment ID for student-course pair |

### Administrative Functions

**`add-authorized-issuer`**
```clarity
(contract-call? .coaching-cert add-authorized-issuer 'SP...)
```
Owner-only function to authorize new certification issuers.

**`remove-authorized-issuer`**
```clarity
(contract-call? .coaching-cert remove-authorized-issuer 'SP...)
```
Owner-only function to revoke issuer authorization.

### Course Functions

**`create-course`**
```clarity
(contract-call? .coaching-cert create-course 
    "Advanced Life Coaching"
    "Comprehensive course on advanced coaching techniques"
    "advanced"
    u1000
    u50
    (some u1))
```
Creates a new course. Requires authorization (owner or authorized issuer).

Parameters:
- name: Course title (max 100 chars)
- description: Course details (max 500 chars)
- level: beginner|intermediate|advanced|expert|master
- duration: Block height duration
- max-students: Enrollment capacity
- prerequisite: Optional course ID that must be completed first

**`update-course-status`**
```clarity
(contract-call? .coaching-cert update-course-status u1 false)
```
Enable or disable a course (instructor only).

### Enrollment Functions

**`enroll-in-course`**
```clarity
(contract-call? .coaching-cert enroll-in-course u1)
```
Enroll in a course. Validates prerequisites, capacity, and prevents duplicates.

**`update-progress`**
```clarity
(contract-call? .coaching-cert update-progress u1 u75)
```
Students update their course progress (0-100).

**`complete-course`**
```clarity
(contract-call? .coaching-cert complete-course u1 u95)
```
Instructors mark enrollments as completed with final score.

### Certification Functions

**`issue-certification`**
```clarity
(contract-call? .coaching-cert issue-certification 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1
    u52560
    "advanced"
    u95)
```
Issue a certification to a coach (authorized issuer only).

Parameters:
- coach: Principal receiving certification
- course-id: Associated course
- validity-period: Blocks until expiration
- level: Certification level
- score: Achievement score (0-100)

**`revoke-certification`**
```clarity
(contract-call? .coaching-cert revoke-certification u1)
```
Revoke a certification (issuer only).

**`renew-certification`**
```clarity
(contract-call? .coaching-cert renew-certification u1 u52560)
```
Extend certification validity period (authorized issuer only).

### Profile Functions

**`register-coach`**
```clarity
(contract-call? .coaching-cert register-coach 
    "Jane Smith"
    "Executive and Leadership Coaching")
```
Register as a coach with name and specialization.

**`update-coach-profile`**
```clarity
(contract-call? .coaching-cert update-coach-profile 
    "Jane Smith"
    "Executive, Leadership, and Career Coaching")
```
Update coach profile information.

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Action requires contract owner |
| u101 | `err-not-found` | Resource not found |
| u102 | `err-already-exists` | Resource already exists |
| u103 | `err-unauthorized` | Insufficient permissions |
| u104 | `err-invalid-status` | Invalid status transition |
| u105 | `err-expired` | Certification expired |
| u106 | `err-not-completed` | Course not completed |
| u107 | `err-invalid-level` | Invalid certification level |
| u108 | `err-prerequisite-missing` | Prerequisite not met |
| u109 | `err-invalid-input` | Invalid input parameters |

## Workflow Example

1. **Setup**: Contract owner adds authorized issuers
2. **Course Creation**: Authorized issuer creates "Beginner Life Coaching" course
3. **Student Enrollment**: Student enrolls in the course
4. **Progress Tracking**: Student updates progress as they complete modules
5. **Course Completion**: Instructor marks course as completed with final score
6. **Certification**: Authorized issuer issues certification to the coach
7. **Validation**: Anyone can verify certification validity
8. **Renewal**: Before expiration, certification can be renewed

## Security Features

- ✅ Role-based access control with multiple permission levels
- ✅ Input validation for all user-provided data
- ✅ Prevents duplicate enrollments and registrations
- ✅ Prerequisite enforcement for course progression
- ✅ Capacity limits to prevent course overflow
- ✅ Certification expiration tracking
- ✅ Immutable audit trail of all actions

## Deployment

Deploy the contract to Stacks blockchain:

```bash
clarinet deploy --network mainnet
```

Or test locally:

```bash
clarinet test
clarinet console
```

## Use Cases

- **Coaching Academies**: Manage certification programs for coaching students
- **Professional Development**: Track continuing education for certified coaches
- **Quality Assurance**: Verify coach credentials before client matching
- **Career Progression**: Document coaching career advancement through levels
- **Compliance**: Maintain certification records for regulatory requirements

