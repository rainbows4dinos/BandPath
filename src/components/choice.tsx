import type { InputHTMLAttributes, ReactNode } from "react";

// Figma Choice: a checkbox (or radio) in a bordered chip that turns ink when
// it's on. Styles are .choice in styles/controls.css. Use it for any
// standalone yes/no a person sets, so they all look and behave alike.
export function Choice({
  children,
  title,
  className,
  type = "checkbox",
  ...input
}: {
  children: ReactNode;
  /** Shown on hover; say it for screen readers too, with aria-describedby. */
  title?: string;
  className?: string;
  type?: "checkbox" | "radio";
} & Omit<InputHTMLAttributes<HTMLInputElement>, "type" | "children" | "className">) {
  return (
    <label className={className ? `choice ${className}` : "choice"} title={title}>
      <input type={type} {...input} />
      <span>{children}</span>
    </label>
  );
}
