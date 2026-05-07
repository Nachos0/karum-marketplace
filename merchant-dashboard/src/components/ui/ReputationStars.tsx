interface ReputationStarsProps {
  score: number
}

export function ReputationStars({ score }: ReputationStarsProps) {
  const stars = Math.round(score / 20)
  return (
    <span style={{ color: 'var(--amber)', fontSize: 12 }}>
      {'★'.repeat(stars)}{'☆'.repeat(5 - stars)}
      <span style={{ color: 'var(--ink-3)', marginInlineStart: 4 }}>
        {score.toLocaleString('ar-IQ')}
      </span>
    </span>
  )
}
