using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.VFX;

public class SlashEffectSpawner : MonoBehaviour
{
    [Header("斬撃エフェクトのプレハブをアタッチ")]
    public GameObject slashPrefab;

    [Header("カメラからどれくらい奥に表示するか")]
    public float distanceFromCamera = 10f;

    [Header("大きさのランダム範囲")]
    public float minScale = 0.8f;
    public float maxScale = 1.5f;

    void Update()
    {
        if (Mouse.current == null) 
            return;

        // 左クリック
        if (Mouse.current.leftButton.wasPressedThisFrame)
        {
            SpawnSlashEffect();
        }
    }

    void SpawnSlashEffect()
    {
        if (slashPrefab == null)
        {
            Debug.LogWarning("斬撃プレハブがセットされていません！");
            return;
        }

        // クリックした画面上の座標を取得
        Vector2 mousePos = Mouse.current.position.ReadValue();
        Vector3 screenPosition = new Vector3(mousePos.x, mousePos.y, distanceFromCamera);

        // スクリーン座標をワールド座標に変換
        Vector3 worldPosition = Camera.main.ScreenToWorldPoint(screenPosition);

        // エフェクトを生成
        GameObject effect = Instantiate(slashPrefab, worldPosition, Quaternion.identity);

        // VFXRendererのAngleパラメータをランダムに設定
        VisualEffect vfx = effect.GetComponent<VisualEffect>();
        if (vfx != null)
        {
            float randomAngle = Random.Range(0f, 10f);
            vfx.SetFloat("Angle", randomAngle);
        }

        // ランダムな大きさを適用
        float randomScale = Random.Range(minScale, maxScale);
        effect.transform.localScale = new Vector3(randomScale, randomScale, randomScale);
        
        Destroy(effect, vfx.GetFloat("LoopTime"));
    }
}