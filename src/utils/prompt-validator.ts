/**
 * Prompt Validator and Helper
 *
 * Analyzes user requests and provides helpful guidance when information is missing
 *
 * 🎓 TEACHING: Smart MCP Design
 * - Don't fail silently - guide the user
 * - Provide helpful error messages
 * - Suggest smart defaults
 * - Make it conversational
 */

/**
 * Validation result with helpful feedback
 */
export interface ValidationResult {
  valid: boolean;
  message?: string;
  suggestion?: string;
  example?: string;
}

/**
 * Validate date format and provide helpful feedback
 */
export function validateDate(date: string | undefined, fieldName: string): ValidationResult {
  if (!date) {
    return {
      valid: false,
      message: `Missing ${fieldName}`,
      suggestion: `Please provide ${fieldName} in YYYY-MM-DD format`,
      example: `Example: "2025-10-19" or you can say "yesterday", "last week", "this month"`,
    };
  }

  // Check format
  const dateRegex = /^\d{4}-\d{2}-\d{2}$/;
  if (!dateRegex.test(date)) {
    return {
      valid: false,
      message: `Invalid ${fieldName} format: "${date}"`,
      suggestion: `${fieldName} must be in YYYY-MM-DD format`,
      example: `Example: "2025-10-19"`,
    };
  }

  // Check if valid calendar date
  const dateObj = new Date(date);
  if (isNaN(dateObj.getTime())) {
    return {
      valid: false,
      message: `Invalid ${fieldName}: "${date}" is not a valid calendar date`,
      suggestion: `Please provide a valid date`,
      example: `Example: "2025-10-19"`,
    };
  }

  // Check if not in the future (more than 1 day ahead)
  const tomorrow = new Date();
  tomorrow.setDate(tomorrow.getDate() + 1);
  tomorrow.setHours(23, 59, 59, 999);

  if (dateObj > tomorrow) {
    return {
      valid: false,
      message: `${fieldName} is in the future: "${date}"`,
      suggestion: `Waybills don't exist for future dates. Did you mean a past date?`,
      example: `Today is ${new Date().toISOString().slice(0, 10)}`,
    };
  }

  return { valid: true };
}

/**
 * Validate date range and provide helpful feedback
 */
export function validateDateRange(
  startDate: string | undefined,
  endDate: string | undefined
): ValidationResult {
  // Check start date
  const startResult = validateDate(startDate, 'start_date');
  if (!startResult.valid) {
    return startResult;
  }

  // Check end date
  const endResult = validateDate(endDate, 'end_date');
  if (!endResult.valid) {
    return endResult;
  }

  // Both dates are valid, check range
  const start = new Date(startDate!);
  const end = new Date(endDate!);

  if (start > end) {
    return {
      valid: false,
      message: `Invalid date range: start_date (${startDate}) is after end_date (${endDate})`,
      suggestion: `Start date must be before or equal to end date`,
      example: `Example: start_date="2025-10-19", end_date="2025-10-21"`,
    };
  }

  // Check if range is too large (warn for very large ranges)
  const diffDays = Math.ceil((end.getTime() - start.getTime()) / (1000 * 60 * 60 * 24));
  if (diffDays > 365) {
    return {
      valid: false,
      message: `Date range too large: ${diffDays} days`,
      suggestion: `Maximum range is 365 days. Please split into smaller periods.`,
      example: `Example: Query by month or quarter instead of full year`,
    };
  }

  return { valid: true };
}

/**
 * Parse natural language dates to YYYY-MM-DD format
 * This is a simple implementation - can be expanded
 */
export function parseNaturalDate(text: string): string | null {
  const today = new Date();
  const yesterday = new Date(today);
  yesterday.setDate(yesterday.getDate() - 1);

  const textLower = text.toLowerCase().trim();

  switch (textLower) {
    case 'today':
      return today.toISOString().slice(0, 10);

    case 'yesterday':
      return yesterday.toISOString().slice(0, 10);

    case 'last week start':
    case 'start of last week': {
      const date = new Date(today);
      date.setDate(date.getDate() - date.getDay() - 7); // Last Sunday
      return date.toISOString().slice(0, 10);
    }

    case 'last week end':
    case 'end of last week': {
      const date = new Date(today);
      date.setDate(date.getDate() - date.getDay() - 1); // Last Saturday
      return date.toISOString().slice(0, 10);
    }

    case 'this month start':
    case 'start of this month': {
      const date = new Date(today.getFullYear(), today.getMonth(), 1);
      return date.toISOString().slice(0, 10);
    }

    case 'last month start':
    case 'start of last month': {
      const date = new Date(today.getFullYear(), today.getMonth() - 1, 1);
      return date.toISOString().slice(0, 10);
    }

    case 'last month end':
    case 'end of last month': {
      const date = new Date(today.getFullYear(), today.getMonth(), 0);
      return date.toISOString().slice(0, 10);
    }

    default:
      return null;
  }
}

/**
 * Generate helpful error message for user
 */
export function formatValidationError(result: ValidationResult): string {
  const lines: string[] = [];

  lines.push('❌ ' + result.message);
  lines.push('');

  if (result.suggestion) {
    lines.push('💡 ' + result.suggestion);
  }

  if (result.example) {
    lines.push('');
    lines.push('📝 ' + result.example);
  }

  lines.push('');
  lines.push('───────────────────────────────────────────────────────');
  lines.push('ℹ️  HELPFUL TIPS:');
  lines.push('───────────────────────────────────────────────────────');
  lines.push('You can use natural language:');
  lines.push('  • "yesterday"');
  lines.push('  • "last week"');
  lines.push('  • "this month"');
  lines.push('  • "October 19 to October 21"');
  lines.push('');
  lines.push('Or specific dates:');
  lines.push('  • start_date: "2025-10-19"');
  lines.push('  • end_date: "2025-10-21"');
  lines.push('');
  lines.push('Common queries:');
  lines.push('  • "Show waybills from yesterday"');
  lines.push('  • "Show waybills from October 19 to 21"');
  lines.push('  • "Show this month\'s waybills"');
  lines.push('  • "What\'s my VAT for last week?"');

  return lines.join('\n');
}

/**
 * Suggest smart defaults based on common use cases
 */
export function suggestDateRange(): { start: string; end: string; description: string } {
  const today = new Date();
  const yesterday = new Date(today);
  yesterday.setDate(yesterday.getDate() - 1);

  const lastWeekStart = new Date(today);
  lastWeekStart.setDate(lastWeekStart.getDate() - 7);

  // Default to last 7 days
  return {
    start: lastWeekStart.toISOString().slice(0, 10),
    end: yesterday.toISOString().slice(0, 10),
    description: 'last 7 days',
  };
}

/**
 * Create helpful "missing info" response
 */
export function createMissingInfoResponse(missingField: string): string {
  const lines: string[] = [];

  lines.push('🤔 I need more information to help you!');
  lines.push('');
  lines.push(`Missing: ${missingField}`);
  lines.push('');
  lines.push('───────────────────────────────────────────────────────');
  lines.push('📅 PLEASE SPECIFY:');
  lines.push('───────────────────────────────────────────────────────');

  if (missingField.includes('date')) {
    lines.push('');
    lines.push('You can say:');
    lines.push('  • "Show waybills from yesterday"');
    lines.push('  • "Show waybills from October 19 to 21, 2025"');
    lines.push('  • "Show waybills from last week"');
    lines.push('  • "Show this month\'s waybills"');
    lines.push('');
    lines.push('Or use specific format:');
    lines.push('  • start_date: "2025-10-19"');
    lines.push('  • end_date: "2025-10-21"');
  }

  lines.push('');
  lines.push('───────────────────────────────────────────────────────');
  lines.push('💡 TIP: Claude will understand natural language!');
  lines.push('───────────────────────────────────────────────────────');
  lines.push('Just ask naturally like:');
  lines.push('  • "What were my sales yesterday?"');
  lines.push('  • "Show me VAT for last week"');
  lines.push('  • "List all deliveries this month"');

  return lines.join('\n');
}

/**
 * Validate TIN format (Georgian tax identification number)
 */
export function validateTin(tin: string | undefined): ValidationResult {
  if (!tin) {
    return { valid: true }; // TIN is optional
  }

  // Georgian TIN is 9 or 11 digits
  if (!/^\d{9}$|^\d{11}$/.test(tin)) {
    return {
      valid: false,
      message: `Invalid TIN format: "${tin}"`,
      suggestion: `TIN must be 9 or 11 digits`,
      example: `Example: "405309884" or "01234567890"`,
    };
  }

  return { valid: true };
}
