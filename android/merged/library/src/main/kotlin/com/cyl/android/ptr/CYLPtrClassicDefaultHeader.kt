// Kotlin translation of android-Ultra-Pull-To-Refresh (MIT, Copyright (c) 2015 liaohuqiu.net), see ../LICENSE.
// [EN] Translated from in.srain.cube.views.ptr.PtrClassicDefaultHeader. Resource names are kept (apps may override them).
//      Accessibility added: the arrow is hidden, the title and last-update texts are read, the spinner is labelled.
// [CN] 译自 PtrClassicDefaultHeader；资源名保持不变（应用可覆盖）。新增无障碍：箭头隐藏，标题与更新时间可朗读，转圈有标签。
package com.cyl.android.ptr

import android.content.Context
import android.content.res.TypedArray
import android.text.TextUtils
import android.util.AttributeSet
import android.view.LayoutInflater
import android.view.View
import android.view.animation.LinearInterpolator
import android.view.animation.RotateAnimation
import android.widget.FrameLayout
import android.widget.TextView
import com.cyl.android.merged.R
import com.cyl.android.ptr.indicator.CYLPtrIndicator
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Original: PtrClassicDefaultHeader. */
open class CYLPtrClassicDefaultHeader @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyle: Int = 0,
) : FrameLayout(context, attrs, defStyle), CYLPtrUIHandler {

    private var mRotateAniTime = 150
    private lateinit var mFlipAnimation: RotateAnimation
    private lateinit var mReverseFlipAnimation: RotateAnimation
    private lateinit var mTitleTextView: TextView
    private lateinit var mRotateView: View
    private lateinit var mProgressBar: View
    private var mLastUpdateTime = -1L
    private lateinit var mLastUpdateTextView: TextView
    private var mLastUpdateTimeKey: String? = null
    private var mShouldShowLastUpdate = false
    private val mLastUpdateTimeUpdater = LastUpdateTimeUpdater()

    init {
        initViews(attrs)
    }

    // [EN] The casts keep the file compiling against old android.jar stubs (non-generic findViewById); they are redundant on API 26+.
    // [CN] 强制转换让文件也能对着旧版 android.jar 桩编译（findViewById 非泛型）；API 26+ 上多余。
    @Suppress("USELESS_CAST")
    protected open fun initViews(attrs: AttributeSet?) {
        val arr: TypedArray = context.obtainStyledAttributes(attrs, R.styleable.PtrClassicHeader, 0, 0)
        mRotateAniTime = arr.getInt(R.styleable.PtrClassicHeader_ptr_rotate_ani_time, mRotateAniTime)
        arr.recycle()
        buildAnimation()
        val header = LayoutInflater.from(context).inflate(R.layout.cube_ptr_classic_default_header, this)
        mRotateView = header.findViewById(R.id.ptr_classic_header_rotate_view)
        mTitleTextView = header.findViewById(R.id.ptr_classic_header_rotate_view_header_title) as TextView
        mLastUpdateTextView = header.findViewById(R.id.ptr_classic_header_rotate_view_header_last_update) as TextView
        mProgressBar = header.findViewById(R.id.ptr_classic_header_rotate_view_progressbar)
        resetView()
    }

    override fun onDetachedFromWindow() {
        super.onDetachedFromWindow()
        mLastUpdateTimeUpdater.stop()
    }

    fun setRotateAniTime(time: Int) {
        if (time == mRotateAniTime || time == 0) return
        mRotateAniTime = time
        buildAnimation()
    }

    /** [EN] Specify the last update time by this key. [CN] 用这个 key 指定上次更新时间。 */
    fun setLastUpdateTimeKey(key: String?) {
        if (TextUtils.isEmpty(key)) return
        mLastUpdateTimeKey = key
    }

    /** [EN] Use an object to specify the last update time. [CN] 用对象指定上次更新时间。 */
    fun setLastUpdateTimeRelateObject(obj: Any) = setLastUpdateTimeKey(obj.javaClass.name)

    private fun newFlip(from: Float, to: Float): RotateAnimation =
        RotateAnimation(from, to, RotateAnimation.RELATIVE_TO_SELF, 0.5f, RotateAnimation.RELATIVE_TO_SELF, 0.5f).also {
            it.interpolator = LinearInterpolator()
            it.duration = mRotateAniTime.toLong()
            it.fillAfter = true
        }

    private fun buildAnimation() {
        mFlipAnimation = newFlip(0f, -180f)
        mReverseFlipAnimation = newFlip(-180f, 0f)
    }

    private fun resetView() {
        hideRotateView()
        mProgressBar.visibility = INVISIBLE
    }

    private fun hideRotateView() {
        mRotateView.clearAnimation()
        mRotateView.visibility = INVISIBLE
    }

    override fun onUIReset(frame: CYLPtrFrameLayout) {
        resetView()
        mShouldShowLastUpdate = true
        tryUpdateLastUpdateTime()
    }

    override fun onUIRefreshPrepare(frame: CYLPtrFrameLayout) {
        mShouldShowLastUpdate = true
        tryUpdateLastUpdateTime()
        mLastUpdateTimeUpdater.start()
        mProgressBar.visibility = INVISIBLE
        mRotateView.visibility = VISIBLE
        mTitleTextView.visibility = VISIBLE
        mTitleTextView.setText(pullDownTextRes(frame))
    }

    private fun pullDownTextRes(frame: CYLPtrFrameLayout): Int =
        if (frame.isPullToRefresh()) R.string.cube_ptr_pull_down_to_refresh else R.string.cube_ptr_pull_down

    override fun onUIRefreshBegin(frame: CYLPtrFrameLayout) {
        mShouldShowLastUpdate = false
        hideRotateView()
        mProgressBar.visibility = VISIBLE
        mTitleTextView.visibility = VISIBLE
        mTitleTextView.setText(R.string.cube_ptr_refreshing)
        tryUpdateLastUpdateTime()
        mLastUpdateTimeUpdater.stop()
    }

    override fun onUIRefreshComplete(frame: CYLPtrFrameLayout) {
        hideRotateView()
        mProgressBar.visibility = INVISIBLE
        mTitleTextView.visibility = VISIBLE
        mTitleTextView.setText(R.string.cube_ptr_refresh_complete)
        // update the last update time
        val key = mLastUpdateTimeKey
        if (!TextUtils.isEmpty(key)) {
            mLastUpdateTime = Date().time
            context.getSharedPreferences(KEY_SHARED_PREFERENCES, 0).edit().putLong(key, mLastUpdateTime).commit()
        }
    }

    private fun tryUpdateLastUpdateTime() {
        if (TextUtils.isEmpty(mLastUpdateTimeKey) || !mShouldShowLastUpdate) {
            mLastUpdateTextView.visibility = GONE
        } else {
            val time = getLastUpdateTime()
            if (TextUtils.isEmpty(time)) {
                mLastUpdateTextView.visibility = GONE
            } else {
                mLastUpdateTextView.visibility = VISIBLE
                mLastUpdateTextView.text = time
            }
        }
    }

    private fun getLastUpdateTime(): String? {
        val key = mLastUpdateTimeKey
        if (mLastUpdateTime == -1L && !TextUtils.isEmpty(key)) {
            mLastUpdateTime = context.getSharedPreferences(KEY_SHARED_PREFERENCES, 0).getLong(key, -1)
        }
        if (mLastUpdateTime == -1L) return null
        val diffTime = Date().time - mLastUpdateTime
        val seconds = (diffTime / 1000).toInt()
        if (diffTime < 0 || seconds <= 0) return null
        val sb = StringBuilder()
        sb.append(context.getString(R.string.cube_ptr_last_update))
        if (seconds < 60) {
            sb.append(seconds).append(context.getString(R.string.cube_ptr_seconds_ago))
        } else {
            val minutes = seconds / 60
            if (minutes > 60) {
                val hours = minutes / 60
                if (hours > 24) {
                    sb.append(SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault()).format(Date(mLastUpdateTime)))
                } else {
                    sb.append(hours).append(context.getString(R.string.cube_ptr_hours_ago))
                }
            } else {
                sb.append(minutes).append(context.getString(R.string.cube_ptr_minutes_ago))
            }
        }
        return sb.toString()
    }

    override fun onUIPositionChange(frame: CYLPtrFrameLayout, isUnderTouch: Boolean, status: Byte, ptrIndicator: CYLPtrIndicator) {
        val offsetToRefresh = frame.getOffsetToRefresh()
        val currentPos = ptrIndicator.getCurrentPosY()
        val lastPos = ptrIndicator.getLastPosY()
        if (currentPos < offsetToRefresh && lastPos >= offsetToRefresh) {
            if (isUnderTouch && status == CYLPtrFrameLayout.PTR_STATUS_PREPARE) {
                crossRotateLineFromBottomUnderTouch(frame)
                mRotateView.clearAnimation()
                mRotateView.startAnimation(mReverseFlipAnimation)
            }
        } else if (currentPos > offsetToRefresh && lastPos <= offsetToRefresh) {
            if (isUnderTouch && status == CYLPtrFrameLayout.PTR_STATUS_PREPARE) {
                crossRotateLineFromTopUnderTouch(frame)
                mRotateView.clearAnimation()
                mRotateView.startAnimation(mFlipAnimation)
            }
        }
    }

    private fun crossRotateLineFromTopUnderTouch(frame: CYLPtrFrameLayout) {
        if (!frame.isPullToRefresh()) {
            mTitleTextView.visibility = VISIBLE
            mTitleTextView.setText(R.string.cube_ptr_release_to_refresh)
        }
    }

    private fun crossRotateLineFromBottomUnderTouch(frame: CYLPtrFrameLayout) {
        mTitleTextView.visibility = VISIBLE
        mTitleTextView.setText(pullDownTextRes(frame))
    }

    private inner class LastUpdateTimeUpdater : Runnable {
        private var mRunning = false

        fun start() {
            if (TextUtils.isEmpty(mLastUpdateTimeKey)) return
            mRunning = true
            run()
        }

        fun stop() {
            mRunning = false
            removeCallbacks(this)
        }

        override fun run() {
            tryUpdateLastUpdateTime()
            if (mRunning) postDelayed(this, 1000)
        }
    }

    private companion object {
        const val KEY_SHARED_PREFERENCES = "cube_ptr_classic_last_update"
    }
}
