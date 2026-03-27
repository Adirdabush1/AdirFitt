Review the code changes in the current project. Focus on:

1. **Bugs & Issues** - Find potential bugs, crashes, or logic errors
2. **SwiftUI Best Practices** - Ensure proper use of @State, @Binding, @ObservedObject, @EnvironmentObject
3. **Performance** - Identify unnecessary re-renders, heavy computations on main thread, or memory leaks
4. **Security** - Check for hardcoded secrets, unsafe data handling, or injection vulnerabilities
5. **Code Quality** - Naming conventions, code duplication, proper error handling

For each issue found, provide:
- **Severity**: Critical / Warning / Suggestion
- **Location**: File and line number
- **Description**: What the issue is
- **Fix**: Suggested solution

Start by running `git diff` to see recent changes, then review the modified files in context.
If no uncommitted changes exist, review the files the user has open or ask which files to review.
