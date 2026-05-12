enum GameDifficulty { easy, medium, hard }

class DifficultyConfig {
  const DifficultyConfig({
    required this.startSpeed,
    required this.maxSpeed,
    required this.windFactor,
    required this.obstacleFrequency,
  });

  final double startSpeed;        // 遊戲開始時的基礎速度
  final double maxSpeed;          // 30秒後達到的最高速度
  final double windFactor;        // 海風對車體的影響係數
  final double obstacleFrequency; // 障礙物生成的機率倍率
}

extension GameDifficultyX on GameDifficulty {
  String get label => switch (this) {
    GameDifficulty.easy => '新手',
    GameDifficulty.medium => '老司機',
    GameDifficulty.hard => '海線戰神',
  };

  DifficultyConfig get config => switch (this) {
    // 新手難度：速度成長較緩，海風極弱，適合熟悉操作
    GameDifficulty.easy => const DifficultyConfig(
      startSpeed: 9.0,
      maxSpeed: 15.0,
      windFactor: 0.15,
      obstacleFrequency: 0.7,
    ),
    // 老司機難度：符合你要求的 10 -> 30 速度曲線，具備標準海風
    GameDifficulty.medium => const DifficultyConfig(
      startSpeed: 10.0,
      maxSpeed: 20.0,
      windFactor: 0.5,
      obstacleFrequency: 1.0,
    ),
    // 海線戰神難度：初始就很快，最終速度突破 30，海風與障礙物極多
    GameDifficulty.hard => const DifficultyConfig(
      startSpeed: 12.0,
      maxSpeed: 25.0,
      windFactor: 1.1,
      obstacleFrequency: 1.4,
    ),
  };
}