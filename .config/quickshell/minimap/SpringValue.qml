import QtQuick

// Spring with the same model as niri: mass = 1, damping = 2 * ratio * sqrt(stiffness).
// Retargeting keeps the current velocity, so interrupted motion stays smooth.
QtObject {
    id: sp

    property real target: 0
    property real value: 0
    property real velocity: 0
    property real stiffness: 1000
    property real ratio: 1.0
    property real epsilon: 0.0001

    function snapToTarget() {
        anim.running = false
        velocity = 0
        value = target
    }

    onTargetChanged: {
        if (Math.abs(target - value) > epsilon || Math.abs(velocity) > epsilon)
            anim.running = true
    }

    Component.onCompleted: snapToTarget()

    property FrameAnimation anim: FrameAnimation {
        running: false

        onTriggered: {
            const dt = Math.min(frameTime, 0.05)
            const steps = Math.max(1, Math.ceil(dt / 0.004))
            const h = dt / steps
            const c = 2 * sp.ratio * Math.sqrt(sp.stiffness)

            let v = sp.value
            let vel = sp.velocity

            for (let i = 0; i < steps; i++) {
                const a = -sp.stiffness * (v - sp.target) - c * vel
                vel += a * h
                v += vel * h
            }

            sp.value = v
            sp.velocity = vel

            if (Math.abs(v - sp.target) < sp.epsilon && Math.abs(vel) < sp.epsilon) {
                sp.value = sp.target
                sp.velocity = 0
                running = false
            }
        }
    }
}
