using UnityEngine;
using UnityEngine.Rendering.Universal;

namespace NonebNi.Art.Pixelation
{
    public class OutlineRendererFeature : ScriptableRendererFeature
    {
        [SerializeField] private RenderingLayerMask outlineLayerMask;
        [SerializeField] private Material compositeMaterial = null!;
        [SerializeField] private Material outlineMaterial = null!;

        private OutlinePass _outlinePass = null!;

        public override void Create()
        {
            _outlinePass = new (compositeMaterial, outlineMaterial)
            {
                renderPassEvent = RenderPassEvent.AfterRenderingOpaques
            };
        }

        public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData renderingData)
        {
            if (renderingData.cameraData.cameraType is CameraType.Game/* or CameraType.SceneView*/) renderer.EnqueuePass(_outlinePass);
        }

    }
}