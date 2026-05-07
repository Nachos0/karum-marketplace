interface EmptyStateProps {
  message: string
}

export function EmptyState({ message }: EmptyStateProps) {
  return (
    <div
      style={{
        padding: '40px 20px',
        textAlign: 'center',
        color: 'var(--ink-3)',
        fontSize: 13,
      }}
    >
      {message}
    </div>
  )
}
